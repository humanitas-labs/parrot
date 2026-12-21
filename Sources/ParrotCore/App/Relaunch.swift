import AppKit
import Foundation

/// "Restart parrot" from the menu, in the app role only.
///
/// The login item does not relaunch an app that exits, and a second copy
/// started while this one still runs exits on the instance lock. So a small
/// shell helper outlives this process: it waits for the exit, then opens the
/// app again through LaunchServices, as Finder would.
enum Relaunch {
    /// Starts the helper, then quits. Keeps running if the helper can't start.
    @MainActor
    static func restart(app: URL) {
        do {
            try helper(waitingFor: ProcessInfo.processInfo.processIdentifier, toOpen: app).run()
        } catch {
            Log.warning("couldn't restart: \(error)")
            return
        }
        Log.info("restarting from the menu")
        NSApp.terminate(nil)
    }

    /// Waits up to 10 s for `pid` to exit, then opens `app`. If the process is
    /// still there, opening it only activates the running copy. The path is an
    /// argument, never part of the script, so no path needs quoting.
    static func helper(waitingFor pid: Int32, toOpen app: URL, with opener: String = "/usr/bin/open") -> Process {
        let script = """
        i=0
        while kill -0 "$1" 2>/dev/null && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
        exec "$2" "$3"
        """
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", script, "sh", String(pid), opener, app.path]
        task.standardInput = FileHandle.nullDevice
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        return task
    }
}
