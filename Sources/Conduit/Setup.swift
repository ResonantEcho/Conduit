import SwiftUI
import ConduitCore

@MainActor
final class SetupState: ObservableObject {
    @Published var step = ""
    @Published var job: Task<Void, Never>?
    @Published var open = false
    @Published var complete = false

    func install(legendary: String, wine: String) {
        guard job == nil else { return }
        let folder = URL.applicationSupportDirectory.appendingPathComponent("Conduit/Components")
        job = Task {
            defer { job = nil }
            for tool in Component.allCases {
                let saved = tool == .legendary ? legendary : wine
                if Epic.executable(saved) { continue }
                do {
                    try Task.checkCancellation()
                    let path = try await tool.install(at: folder) { status in
                        await MainActor.run { self.step = status }
                    }
                    UserDefaults.standard.set(path.path, forKey: tool == .wine ? "winePath" : "legendaryPath")
                } catch {
                    step = Task.isCancelled ? "Setup canceled. You can resume at any time." :
                        "\(tool.rawValue): \(error.localizedDescription)"
                    return
                }
            }
            step = ""
            complete = true
            open = false
        }
    }
}

struct ConduitHome: View {
    @AppStorage("legendaryPath") private var legendary = ""
    @AppStorage("winePath") private var wine = ""
    @StateObject private var setup = SetupState()

    var body: some View {
        VStack(spacing: 0) {
            if !Epic.executable(legendary) || !Epic.executable(wine) {
                HStack {
                    Text("Finish setup to use all game features.")
                    Spacer()
                    Button("Set up components") { setup.open = true }
                }.padding(.horizontal, 24).padding(.vertical, 7)
            }
            TabView {
                EpicView().tabItem { Label("Epic Games", systemImage: "square.grid.2x2") }
                Launcher().tabItem { Label("Steam", systemImage: "gamecontroller") }
            }
        }
        .frame(width: 720, height: 610)
        .preferredColorScheme(.dark)
        .onAppear {
            setup.open = !setup.complete && (!Epic.executable(legendary) || !Epic.executable(wine))
        }
        .sheet(isPresented: $setup.open) {
            VStack(alignment: .leading, spacing: 18) {
                Label("Set up Conduit", systemImage: "gamecontroller.fill").font(.title.bold())
                Text("Conduit downloads and verifies missing components for your account. Existing selections are kept.")
                row("Legendary", "Epic sign-in and downloads", legendary)
                row("Wine", "Windows games on Apple Silicon", wine)
                Divider()
                if setup.step.isEmpty {
                    Text("Internet required. macOS may also prompt you to install Rosetta for Wine.")
                } else {
                    Text(setup.step).textSelection(.enabled)
                }
                HStack {
                    if let job = setup.job {
                        ProgressView().controlSize(.small)
                        Spacer()
                        Button("Cancel") { job.cancel() }
                    } else {
                        Button("Set up later") { setup.open = false }
                        Spacer()
                        Button(!Epic.executable(legendary) && !Epic.executable(wine) ?
                               "Install Wine & Legendary" : "Install missing component") {
                            setup.install(legendary: legendary, wine: wine)
                        }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .padding(26).frame(width: 470).fixedSize(horizontal: false, vertical: true)
            .interactiveDismissDisabled(setup.job != nil)
        }
    }

    private func row(_ name: String, _ detail: String, _ path: String) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(name).bold()
                Text(detail).foregroundStyle(.secondary)
            }
            Spacer()
            let present = Epic.executable(path)
            Text(present ? "Ready" : "Required").foregroundStyle(present ? Color.mint : .secondary)
        }
    }
}
