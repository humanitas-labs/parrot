import XCTest
@testable import ParrotCore

final class RelaunchTests: XCTestCase {
    /// `touch` stands in for `open`: the file appears when the app would open.
    private func marker() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("parrot relaunch $(id) '\(UUID().uuidString)'")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    func testOpensTheAppOnlyAfterTheProcessExits() throws {
        let old = Process()
        old.executableURL = URL(fileURLWithPath: "/bin/sleep")
        old.arguments = ["30"]
        try old.run()
        defer { if old.isRunning { old.terminate() } }

        let app = marker()
        let helper = Relaunch.helper(waitingFor: old.processIdentifier, toOpen: app, with: "/usr/bin/touch")
        try helper.run()
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertTrue(helper.isRunning)
        XCTAssertFalse(FileManager.default.fileExists(atPath: app.path))

        old.terminate()
        old.waitUntilExit()
        helper.waitUntilExit()
        XCTAssertEqual(helper.terminationStatus, 0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: app.path))
    }

    func testOpensWithTheSystemOpener() {
        let app = URL(fileURLWithPath: "/Applications/Parrot.app")
        let arguments = Relaunch.helper(waitingFor: 42, toOpen: app).arguments ?? []
        XCTAssertEqual(Array(arguments.suffix(3)), ["42", "/usr/bin/open", "/Applications/Parrot.app"])
    }
}
