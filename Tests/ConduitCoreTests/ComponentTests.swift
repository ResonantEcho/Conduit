import XCTest
@testable import ConduitCore

final class ComponentTests: XCTestCase {
    func testCorruptDownloadsRejected() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("incorrect".utf8).write(to: file)
        for component in Component.allCases {
            XCTAssertThrowsError(try component.verify(file))
        }
    }

    func testRejectsExternalSymlinks() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: root.appendingPathComponent("legendary").path,
                                                  withDestinationPath: "/bin/sh")
        XCTAssertNil(Component.legendary.locate(in: root))
    }

    @MainActor
    func testCleanMacSetup() async throws {
        guard ProcessInfo.processInfo.environment["CONDUIT_VERIFY_RUNTIME"] == "1"
        else { throw XCTSkip("Set CONDUIT_VERIFY_RUNTIME=1 to test live downloads.") }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Clean Mac \(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        for component in Component.allCases {
            let executable = try await component.install(at: root) { print($0) }
            let reused = try await component.install(at: root) { _ in XCTFail("Redownloaded runtime") }
            XCTAssertEqual(executable, reused)
            let test = Process()
            test.executableURL = executable
            test.arguments = ["--version"]
            test.environment = ProcessInfo.processInfo.environment.merging([
                "LEGENDARY_CONFIG_PATH": root.appendingPathComponent("config").path,
                "WINEPREFIX": root.appendingPathComponent("test").path
            ]) { _, new in new }
            try test.run()
            test.waitUntilExit()
            XCTAssertEqual(test.terminationStatus, 0)
        }
    }
}
