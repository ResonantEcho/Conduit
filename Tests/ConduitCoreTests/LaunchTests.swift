import XCTest
@testable import ConduitCore

final class LaunchTests: XCTestCase {
    let wine = URL(fileURLWithPath: "/bin/sh")

    func testSteamAndStoryModeAreSeparate() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Test Games " + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let bottle = Bottle(root: root)
        let game = try Game.legacy()
        XCTAssertEqual(game.steamID, 271590)
        XCTAssertThrowsError(try bottle.plan(.play(game), wine: wine))
        try FileManager.default.createDirectory(at: bottle.client.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: bottle.client)
        let plain = try bottle.plan(.steam, wine: wine)
        XCTAssertEqual(plain.arguments, [bottle.client.path])
        let play = try bottle.plan(.play(game), wine: wine)
        XCTAssertEqual(play.arguments, [bottle.client.path, "-applaunch", "271590", "-nobattleye"])
        XCTAssertEqual(play.environment?["WINEPREFIX"], bottle.prefix.path)
        XCTAssertEqual(play.currentDirectoryURL?.path, bottle.client.deletingLastPathComponent().path)
    }

    func testInstallerValidation() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let installer = root.appendingPathComponent("SteamSetup.exe")
        try Data().write(to: installer)
        let bottle = Bottle(root: root)
        XCTAssertThrowsError(try bottle.plan(.install(wine), wine: wine))
        XCTAssertThrowsError(try bottle.plan(.install(installer), wine: root))
        XCTAssertEqual(try bottle.plan(.install(installer), wine: wine).arguments, [installer.path])
        XCTAssertFalse(FileManager.default.fileExists(atPath: bottle.prefix.path))
    }
}
