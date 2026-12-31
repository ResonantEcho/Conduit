import XCTest
@testable import ConduitCore

final class EpicTests: XCTestCase {
    let epic = Epic(root: FileManager.default.temporaryDirectory.appendingPathComponent("Test Folder \(UUID())"))

    func testLibraryJoin() throws {
        let owned = Data(#"[{"app_name":"X","app_title":"Zed"},{"app_name":"Y","app_title":"Alpha"},{"app_name":"X","app_title":"Duplicate"},{"app_name":"-y","app_title":"Invalid"}]"#.utf8)
        let local = Data(#"[{"app_name":"X","platform":"Windows"},{"app_name":"Y","platform":"Mac"},{"app_name":"Y","platform":"Windows","is_dlc":true}]"#.utf8)
        let games = try EpicGame.library(owned: owned, local: local)
        XCTAssertEqual(games.map(\.id), ["Y", "X"])
        XCTAssertEqual(games.map(\.installed), [false, true])
        XCTAssertThrowsError(try EpicGame.library(owned: Data(), local: local))
    }

    func testWindowsOnly() throws {
        XCTAssertEqual(try epic.arguments(.owned), ["list-games", "--platform", "Windows", "--json"])
        XCTAssertEqual(try epic.arguments(.login), ["auth", "--disable-webview"])
        XCTAssertEqual(try epic.arguments(.install("Foo_1")), ["-y", "install", "Foo_1", "--platform", "Windows",
            "--base-path", epic.games.path, "--skip-dlcs", "--skip-sdl"])
        for id in ["--help", "..", "../x", "x/y", "", "a b"] {
            XCTAssertThrowsError(try epic.arguments(.install(id)))
            XCTAssertThrowsError(try epic.arguments(.play(id, URL(fileURLWithPath: "/bin/sh"))))
        }
    }

    func testIsolatedLaunch() throws {
        defer { try? FileManager.default.removeItem(at: epic.root.deletingLastPathComponent()) }
        let wine = URL(fileURLWithPath: "/bin/sh")
        let process = try epic.prepare(.play("WinTest", wine), tool: "/bin/sh")
        let prefix = epic.root.appendingPathComponent("Prefixes/WinTest").path
        XCTAssertEqual(process.arguments, ["launch", "WinTest", "--wine", wine.path, "--wine-prefix", prefix])
        XCTAssertEqual(process.environment?["WINEPREFIX"], prefix)
        XCTAssertEqual(process.environment?["LEGENDARY_CONFIG_PATH"], epic.config.path)
        XCTAssertThrowsError(try epic.prepare(.login, tool: epic.root.path))
    }
}
