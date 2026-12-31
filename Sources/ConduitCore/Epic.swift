import Foundation

public struct EpicGame: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let installed: Bool

    public static func library(owned: Data, local: Data) throws -> [EpicGame] {
        struct Item: Decodable { let app_name, app_title: String }
        struct Install: Decodable { let app_name, platform: String; let is_dlc: Bool? }
        let decoder = JSONDecoder()
        let games = try decoder.decode([Item].self, from: owned)
        let installs = try decoder.decode([Install].self, from: local)
        let windows = Set(installs.filter { $0.platform == "Windows" && $0.is_dlc != true }.map(\.app_name))
        var seen = Set<String>()
        return games.compactMap { item -> EpicGame? in
            let id = item.app_name
            guard Epic.valid(id), seen.insert(id).inserted else { return nil }
            return EpicGame(id: id, title: item.app_title, installed: windows.contains(id))
        }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
}

public struct Epic: Sendable {
    public enum Action: Sendable {
        case login, logout, owned, installed, install(String), play(String, URL)
    }

    public let root: URL
    public init(root: URL) { self.root = root.appendingPathComponent("Conduit/Epic") }
    public var games: URL { root.appendingPathComponent("Games") }
    public var config: URL { root.appendingPathComponent("Legendary") }
    static func valid(_ id: String) -> Bool {
        !id.isEmpty && !id.hasPrefix("-") && id.utf8.count <= 255 &&
        id.utf8.allSatisfy { (48...57).contains($0) || (65...90).contains($0) ||
            (97...122).contains($0) || [45, 95, 46].contains($0) } && id != "." && id != ".."
    }

    public func arguments(_ action: Action) throws -> [String] {
        switch action {
        case .login: return ["auth", "--disable-webview"]
        case .logout: return ["auth", "--delete"]
        case .owned: return ["list-games", "--platform", "Windows", "--json"]
        case .installed: return ["list-installed", "--json"]
        case .install(let id):
            guard Self.valid(id) else { throw CocoaError(.fileReadCorruptFile) }
            return ["-y", "install", id, "--platform", "Windows", "--base-path", games.path,
                    "--skip-dlcs", "--skip-sdl"]
        case .play(let id, let wine):
            guard Self.valid(id) else { throw CocoaError(.fileReadCorruptFile) }
            return ["launch", id, "--wine", wine.path, "--wine-prefix",
                    root.appendingPathComponent("Prefixes/\(id)").path]
        }
    }

    public static func executable(_ path: String) -> Bool {
        path.hasPrefix("/") && FileManager.default.isExecutableFile(atPath: path) &&
        (try? URL(fileURLWithPath: path).resolvingSymlinksInPath()
            .resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
    }

    public func prepare(_ action: Action, tool: String) throws -> Process {
        guard Self.executable(tool) else { throw CocoaError(.fileNoSuchFile) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = try arguments(action)
        let fm = FileManager.default
        try fm.createDirectory(at: config, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var env = ProcessInfo.processInfo.environment
        env["LEGENDARY_CONFIG_PATH"] = config.path
        env["PYTHONUTF8"] = "1"
        if case .install = action {
            try fm.createDirectory(at: games, withIntermediateDirectories: true)
        }
        if case .play(let id, let wine) = action {
            guard Self.executable(wine.path) else { throw CocoaError(.fileNoSuchFile) }
            let prefix = root.appendingPathComponent("Prefixes/\(id)")
            try fm.createDirectory(at: prefix, withIntermediateDirectories: true)
            env["WINEPREFIX"] = prefix.path
        }
        process.environment = env
        process.currentDirectoryURL = root
        process.standardError = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        return process
    }
}
