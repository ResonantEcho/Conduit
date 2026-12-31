import SwiftUI
import AppKit
import ConduitCore

@main
struct ConduitApp: App {
    init() {
        if CommandLine.arguments.contains("--check-profile") {
            do {
                let game = try Game.legacy()
                print("Loaded packaged profile: \(game.title) (\(game.steamID))")
                exit(0)
            } catch {
                print(error.localizedDescription)
                exit(1)
            }
        }
    }

    var body: some Scene {
        Window("Conduit", id: "main") {
            TabView {\n                EpicView().tabItem { Label("Epic Games", systemImage: "square.grid.2x2") }\n                Launcher().tabItem { Label("Steam", systemImage: "gamecontroller") }\n            }.frame(width: 720, height: 590).preferredColorScheme(.dark)
        }
        .windowResizability(.contentSize)
    }
}

struct Launcher: View {
    @AppStorage("winePath") private var winePath = ""
    @State private var status = "Choose a trusted Wine executable to begin."
    @State private var installed = false
    @State private var active = 0
    private let game = try? Game.legacy()
    private let bottle = Bottle(root: URL.applicationSupportDirectory)

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Label("Conduit", systemImage: "gamecontroller.fill").font(.title.bold())
                Spacer()
                Text("0.2.0  •  Development").foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 9) {
                Text("STEAM   /   UNVERIFIED").font(.caption.bold()).foregroundStyle(.mint)
                Text(game?.title ?? "Profile unavailable").font(.title.bold())
                Text("Story Mode only. GTA Online is unsupported.")
                Text("Suggested graphics: \(game?.suggestedGraphics ?? "Unknown"). Configure separately.")
                    .foregroundStyle(.secondary)
                Button("Launch Story Mode", systemImage: "play.fill") {
                    if let game { start(.play(game)) }
                }
                .buttonStyle(.borderedProminent).tint(.mint).foregroundStyle(.black)
                .disabled(!installed || winePath.isEmpty || game == nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
            .background(LinearGradient(colors: [.indigo.opacity(0.42), .teal.opacity(0.18)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 16))
            HStack {
                Text(winePath.isEmpty ? "Wine not selected" : winePath)
                    .lineLimit(1).truncationMode(.middle).help(winePath)
                Spacer()
                Button("Select Wine…") {
                    if let file = choose("Select a trusted Wine executable") {
                        winePath = file.path
                        status = "Wine selected. Open Steam or install it using the default location."
                    }
                }
            }
            Divider()
            HStack {
                Label(installed ? "Steam detected" : "Windows Steam", systemImage: "shippingbox")
                Spacer()
                Link("Get installer", destination: URL(string: "https://store.steampowered.com/about/")!)
                Button(installed ? "Open Steam" : "Install Steam…") {
                    if installed { start(.steam) }
                    else if let file = choose("Run official SteamSetup.exe with Wine") { start(.install(file)) }
                }.disabled(winePath.isEmpty)
                Button("Refresh") { installed = bottle.installed }
            }
            Text(status).font(.callout).foregroundStyle(.secondary)
                .frame(height: 40, alignment: .topLeading).textSelection(.enabled)
        }
        .padding(26).frame(width: 610).preferredColorScheme(.dark)
        .onAppear {
            installed = bottle.installed
            if !winePath.isEmpty { status = "Using saved Wine path. Install Legacy in Windows Steam before launching." }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            installed = bottle.installed
        }
    }

    private func choose(_ title: String) -> URL? {
        let panel = NSOpenPanel()
        panel.message = title
        panel.showsHiddenFiles = true
        panel.treatsFilePackagesAsDirectories = true
        return panel.runModal() == .OK ? panel.url : nil
    }

    private func start(_ request: Request) {
        do {
            let process = try bottle.plan(request, wine: URL(fileURLWithPath: winePath))
            try FileManager.default.createDirectory(at: bottle.prefix, withIntermediateDirectories: true)
            let ticket = active + 1
            process.terminationHandler = { child in
                let code = child.terminationStatus
                Task { @MainActor in
                    guard ticket == active else { return }
                    installed = bottle.installed
                    status = code == 0 ? "Wine command completed. Check the Steam or game window." :
                        "Wine exited with code \(code). Check the runtime and Steam installation."
                }
            }
            try process.run()
            active = ticket
            status = "Request sent to Wine. Check the Windows application for progress."
        } catch { status = error.localizedDescription }
    }
}
