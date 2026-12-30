import Foundation

public enum SetupError: Error, LocalizedError {
    case profile, runtime, steam, installer
    public var errorDescription: String? {
        switch self {
        case .profile: "The bundled game profile is missing or invalid."
        case .runtime: "Select an executable Wine runtime."
        case .steam: "Install Windows Steam in the Conduit prefix first."
        case .installer: "Choose the official SteamSetup.exe installer."
        }
    }
}

public struct Game: Decodable, Sendable {
    public let title: String
    public let steamID: UInt32
    public let mode: String
    public let suggestedGraphics: String
    public let storyOnly: Bool

    public static func legacy() throws -> Game {
        // SwiftPM uses a separate bundle in tests and when running from source.
        // Packaged apps must resolve their own sealed resources, even on a build machine.
        let resources = Bundle.main.bundleURL.pathExtension == "app" ? Bundle.main : Bundle.module
        guard let url = resources.url(forResource: "gta-v-legacy", withExtension: "json", subdirectory: "Profiles"),
              let game = try? JSONDecoder().decode(Game.self, from: Data(contentsOf: url)),
              game.steamID == 271590, game.storyOnly else { throw SetupError.profile }
        return game
    }
}

public enum Request {
    case install(URL), steam, play(Game)
}

public struct Bottle: Sendable {
    public let prefix: URL
    public init(root: URL) {
        prefix = root.appendingPathComponent("Conduit/Bottles/steam", isDirectory: true)
    }

    public var client: URL {
        prefix.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe")
    }

    private func regularFile(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
    }

    public var installed: Bool { regularFile(client) }

    // Planning never launches processes or writes to disk.
    public func plan(_ request: Request, wine: URL) throws -> Process {
        guard wine.isFileURL, regularFile(wine),
              FileManager.default.isExecutableFile(atPath: wine.path) else { throw SetupError.runtime }
        let process = Process()
        process.executableURL = wine
        var env = ProcessInfo.processInfo.environment
        env["WINEPREFIX"] = prefix.path
        process.environment = env
        switch request {
        case .install(let url):
            guard url.isFileURL, url.lastPathComponent.lowercased() == "steamsetup.exe",
                  regularFile(url) else { throw SetupError.installer }
            process.arguments = [url.path]
            process.currentDirectoryURL = url.deletingLastPathComponent()
        case .steam, .play:
            guard installed else { throw SetupError.steam }
            var args = [client.path]
            if case .play(let game) = request {
                args += ["-applaunch", String(game.steamID)]
                if game.storyOnly { args.append("-nobattleye") }
            }
            process.arguments = args
            process.currentDirectoryURL = client.deletingLastPathComponent()
        }
        return process
    }
}
