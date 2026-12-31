import Foundation
import CryptoKit

public enum Component: String, CaseIterable, Sendable {
    case legendary = "Legendary", wine = "Wine"

    public var version: String { self == .wine ? "1.0.2" : "0.21.1" }
    var url: URL {
        switch self {
        case .legendary:
            URL(string: "https://github.com/legendary-gl/legendary/releases/download/0.21.1/legendary_macOS_arm64")!
        case .wine:
            URL(string: "https://github.com/MartijnBud/grapple-releases/releases/download/v0.2.5-beta.1/grapple-wine-1.0.2.tar.xz")!
        }
    }
    var digest: String {
        self == .wine ? "db4925788bef2f83404bb685e2304cb923d62c5759312ee639822aaf85b34a5c" :
            "d87978321dba9cb731fab40c72f0a30bed55baca8b5341ab21024c5733cd837e"
    }

    func verify(_ file: URL) throws {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 1_048_576), !chunk.isEmpty {
            try Task.checkCancellation()
            hash.update(data: chunk)
        }
        guard hash.finalize().map({ String(format: "%02x", $0) }).joined() == digest else {
            throw InstallFailure("Checksum mismatch. The download was discarded.")
        }
    }

    func locate(in folder: URL) -> URL? {
        let paths = self == .legendary ? ["legendary"] :
            ["grapple-wine/bin/wine", "grapple-wine/bin/wine64", "bin/wine", "bin/wine64"]
        for path in paths {
            let file = folder.appendingPathComponent(path)
            let real = file.resolvingSymlinksInPath().path
            guard real.hasPrefix(folder.resolvingSymlinksInPath().path + "/"),
                  Epic.executable(file.path) else { continue }
            if self == .wine && !Epic.executable(file.deletingLastPathComponent().appendingPathComponent("wineserver").path) {
                continue
            }
            return file
        }
        return nil
    }

    public func install(at root: URL, report: @Sendable (String) async -> Void) async throws -> URL {
        let fm = FileManager.default
        let destination = root.appendingPathComponent("\(rawValue)-\(version)")
        if let existing = locate(in: destination) { return existing }
        let work = root.appendingPathComponent(UUID().uuidString)
        let payload = work.appendingPathComponent("payload")
        try fm.createDirectory(at: payload, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: work) }
        await report("Downloading \(rawValue)…")
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let (file, response) = try await session.download(from: url)
        defer { try? fm.removeItem(at: file) }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw InstallFailure("Download unavailable. Check GitHub access and retry.")
        }
        await report("Verifying \(rawValue)…")
        try verify(file)
        if self == .legendary {
            let binary = payload.appendingPathComponent("legendary")
            try fm.copyItem(at: file, to: binary)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path)
        } else {
            await report("Unpacking Wine…")
            let tar = Process()
            tar.executableURL = URL(fileURLWithPath: "/usr/bin/tar")
            tar.arguments = ["-xf", file.path, "-C", payload.path]
            try tar.run()
            tar.waitUntilExit()
            guard tar.terminationStatus == 0 else {
                throw InstallFailure("Wine extraction failed. Check disk space and retry.")
            }
        }
        try Task.checkCancellation()
        guard locate(in: payload) != nil else { throw InstallFailure("Missing runtime files in \(rawValue).") }
        if fm.fileExists(atPath: destination.path) {
            _ = try fm.replaceItemAt(destination, withItemAt: payload)
        } else {
            try fm.moveItem(at: payload, to: destination)
        }
        guard let installed = locate(in: destination) else { throw InstallFailure("Could not activate \(rawValue).") }
        return installed
    }
}

private struct InstallFailure: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
