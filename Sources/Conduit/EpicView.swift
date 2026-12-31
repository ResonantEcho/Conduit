import SwiftUI
import AppKit
import ConduitCore

@MainActor
final class EpicSession: ObservableObject {
    @Published var games: [EpicGame] = []
    @Published var message = "Select Legendary, then sign in or refresh an existing session."
    @Published var busy = false
    @Published var awaitingCode = false
    @Published var code = ""
    @Published var connected = false
    private let epic = Epic(root: .applicationSupportDirectory)
    private var running: Process?
    private var input: Pipe?
    private var cancelled = false

    func submit() {
        let value = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let input, running?.isRunning == true, !value.isEmpty,
              value.utf8.count <= 512, !value.contains(where: { $0.isWhitespace }) else {
            message = "Paste only the authorizationCode value from the browser."
            return
        }
        code = ""
        awaitingCode = false
        message = "Checking Epic sign-in…"
        do {
            try input.fileHandleForWriting.write(contentsOf: Data((value + "\n").utf8))
            try input.fileHandleForWriting.close()
        } catch { message = "The sign-in request expired. Try again." }
        self.input = nil
    }

    func cancel() {
        cancelled = true
        code = ""
        awaitingCode = false
        try? input?.fileHandleForWriting.close()
        if let running, running.isRunning { running.interrupt() }
        message = "Stopping Legendary…"
    }

    private func execute(_ action: Epic.Action, tool: String, capture: Bool = false) async throws -> Data {
        if cancelled { throw CancellationError() }
        let process = try epic.prepare(action, tool: tool)
        let output = capture ? Pipe() : nil
        if let output { process.standardOutput = output }
        if case .login = action {
            let pipe = Pipe()
            process.standardInput = pipe
            input = pipe
        }
        defer {
            running = nil
            input = nil
            awaitingCode = false
            code = ""
        }
        try process.run()
        running = process
        awaitingCode = input != nil
        let data = try await Task.detached {
            let bytes = try output?.fileHandleForReading.readToEnd() ?? Data()
            process.waitUntilExit()
            return bytes
        }.value
        if cancelled { throw CancellationError() }
        guard process.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
        return data
    }

    func perform(_ action: Epic.Action, tool: String) {
        guard !busy else { return }
        guard Epic.executable(tool) else {
            message = "Choose a trusted, executable macOS Legendary binary."
            return
        }
        busy = true
        cancelled = false
        Task {
            defer { busy = false }
            var failure = "Library unavailable. Check the connection and sign in again."
            do {
                switch action {
                case .login:
                    message = "Sign in through your browser. Paste the one-time authorizationCode below."
                    failure = "Sign-in failed. Start again and use a fresh authorization code."
                    _ = try await execute(action, tool: tool)
                case .logout:
                    failure = "Could not remove the local Epic session."
                    _ = try await execute(action, tool: tool)
                    reset()
                    message = "Signed out. Game files remain installed."
                    return
                case .install:
                    message = "Installing game files. Large downloads can take a while."
                    failure = "Installation failed. Check free space and network access, then retry."
                    _ = try await execute(action, tool: tool)
                case .play:
                    message = "Requesting launch…"
                    failure = "Launch failed. Check Wine, game updates and publisher requirements."
                    _ = try await execute(action, tool: tool)
                    message = "Launch request sent. Check the game window."
                    return
                default: break
                }
                message = "Reading your Windows library…"
                let owned = try await execute(.owned, tool: tool, capture: true)
                let local = try await execute(.installed, tool: tool, capture: true)
                games = try EpicGame.library(owned: owned, local: local)
                connected = true
                message = "\(games.count) games • \(games.filter(\.installed).count) installed"
                if case .install(let id) = action, !games.contains(where: { $0.id == id && $0.installed }) {
                    message = "Legendary did not confirm installation. Check storage and retry."
                }
            } catch {
                message = cancelled ? "Stopped. Partial downloads may remain." : failure
            }
        }
    }

    func reset() {
        games = []
        connected = false
        code = ""
        message = "Sign in or refresh the library."
    }
}

struct EpicView: View {
    @StateObject private var session = EpicSession()
    @AppStorage("legendaryPath") private var tool = ""
    @AppStorage("winePath") private var wine = ""
    @State private var search = ""
    @State private var pending: EpicGame?
    private var filtered: [EpicGame] {
        session.games.filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Epic Games", systemImage: "square.grid.2x2.fill").font(.title.bold())
                Spacer()
                Button(session.connected ? "Sign out" : "Sign in") {
                    session.perform(session.connected ? .logout : .login, tool: tool)
                }.buttonStyle(.borderedProminent).disabled(session.busy || tool.isEmpty)
                Button("Refresh") { session.perform(.owned, tool: tool) }
                    .disabled(session.busy || tool.isEmpty)
            }
            HStack {
                Button(tool.isEmpty ? "Choose Legendary…" : "Legendary: \(URL(fileURLWithPath: tool).lastPathComponent)") {
                    if let path = choose("Select the trusted Legendary CLI executable") {
                        session.reset()
                        tool = path
                    }
                }.help(tool)
                Link("Get Legendary", destination: URL(string: "https://github.com/legendary-gl/legendary/releases/latest")!)
                Spacer()
                Button(wine.isEmpty ? "Choose Wine…" : "Wine: \(URL(fileURLWithPath: wine).lastPathComponent)") {
                    if let path = choose("Select Wine for Windows games") { wine = path }
                }.help(wine)
            }.disabled(session.busy)
            HStack {
                if session.busy { ProgressView().controlSize(.small) }
                Text(session.message).font(.callout)
                Spacer()
                if session.busy { Button("Cancel") { session.cancel() } }
            }.padding(12).background(.teal.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
            if session.awaitingCode {
                HStack {
                    SecureField("One-time authorization code", text: $session.code)
                        .onSubmit { session.submit() }
                    Button("Connect") { session.submit() }
                    Link("Open browser", destination: URL(string: "https://legendary.gl/epiclogin")!)
                }
            }
            TextField("Search your Windows games", text: $search).textFieldStyle(.roundedBorder)
            if filtered.isEmpty {
                ContentUnavailableView(session.connected ? "No matching games" : "Connect your Epic library",
                    systemImage: "gamecontroller", description: Text(session.connected ?
                        "Try a different search or refresh the library." :
                        "Select Legendary to access your Windows games. Wine is only required for play."))
            } else {
                List(filtered) { game in
                    HStack {
                        Image(systemName: game.installed ? "checkmark.circle.fill" : "arrow.down.circle")
                            .foregroundStyle(game.installed ? Color.mint : Color.secondary)
                        Text(game.title).lineLimit(2)
                        Spacer()
                        if game.installed {
                            Button("Update") { pending = game }
                            Button("Play") { session.perform(.play(game.id, URL(fileURLWithPath: wine)), tool: tool) }
                                .disabled(!Epic.executable(wine))
                        } else {
                            Button("Install") { pending = game }
                        }
                    }.padding(.vertical, 5).buttonStyle(.borderless)
                }.disabled(session.busy).listStyle(.inset)
            }
            HStack {
                Text("Windows games • Compatibility varies by title")
                Spacer()
                Text("Conduit 0.2.0  •  Build 2")
            }.font(.caption).foregroundStyle(.secondary)
        }
        .padding(22)
        .alert(item: $pending) { game in
            Alert(title: Text("\(game.installed ? "Update" : "Install") \(game.title)?"),
                  message: Text("Legendary will download the Windows files to Conduit’s Epic Games folder. Large games may require over 100 GB. Optional DLC is excluded."),
                  primaryButton: .default(Text("Continue")) { session.perform(.install(game.id), tool: tool) },
                  secondaryButton: .cancel())
        }
        .onAppear {
            if tool.isEmpty {
                let home = FileManager.default.homeDirectoryForCurrentUser.path
                tool = ["/opt/homebrew/bin/legendary", "/usr/local/bin/legendary", home + "/.local/bin/legendary"]
                    .first(where: Epic.executable) ?? ""
            }
        }
    }

    private func choose(_ prompt: String) -> String? {
        let panel = NSOpenPanel()
        panel.message = prompt
        panel.showsHiddenFiles = true
        panel.treatsFilePackagesAsDirectories = true
        guard panel.runModal() == .OK, let path = panel.url?.path, Epic.executable(path) else { return nil }
        return path
    }
}
