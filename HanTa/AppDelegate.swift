import AppKit
import InputMethodKit
import os

extension Logger {
    /// Never log what the user types.
    static let hanta = Logger(subsystem: "io.github.emotionq.HanTa", category: "app")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var server: IMKServer?
    private var terminationSignal: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        SafetyValve.shared.recordLaunch()
        exitCleanlyOnTermination()

        // Read the name from Info.plist: a second copy of the string could drift, and then no key would ever arrive.
        guard let name = Bundle.main.object(forInfoDictionaryKey: "InputMethodConnectionName") as? String,
              let server = IMKServer(name: name, bundleIdentifier: Bundle.main.bundleIdentifier)
        else {
            Logger.hanta.fault("IMKServer did not start")
            return
        }
        self.server = server
        Logger.hanta.notice("IMKServer started, safe mode: \(SafetyValve.shared.isOn)")
    }

    func applicationWillTerminate(_ notification: Notification) {
        SafetyValve.shared.recordCleanExit()
    }

    /// `killall HanTa` is how a new build or safe mode takes effect, so SIGTERM must not count as a crash.
    private func exitCleanlyOnTermination() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        terminationSignal = source
    }
}
