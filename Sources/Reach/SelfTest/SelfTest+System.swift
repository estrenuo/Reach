import AppKit
import ReachKit

extension SelfTest {
    /// S-019: commands rank among apps, Confirm shows a row first, Esc goes
    /// back, and Eject lists disks. S-066: the captures and their folder.
    /// Every run goes to a recorder, so nothing is really captured.
    static func checkSystem(model: AppModel) async {
        guard let launcher = model.launcher else { return }
        let lm = model.launcherModel
        let settings = SystemSettings.shared
        var ran: [SystemRun] = []
        lm.runSystem = { ran.append($0); return true }
        lm.system.disks = { [Disk(name: "Backup", url: URL(fileURLWithPath: "/Volumes/Backup")),
                             Disk(name: "USB Stick", url: URL(fileURLWithPath: "/Volumes/USB Stick"))] }
        defer {
            settings.reset()
            lm.runSystem = { _ in true }
            lm.system.disks = { Disk.ejectable() }
        }

        launcher.show()
        lm.query = "sleep"
        check("sleep offers Sleep and Sleep Displays", lm.results.first?.id == "system:sleep"
              && lm.results.contains { $0.id == "system:sleepDisplays" }, lm.results.map(\.title).joined(separator: ", "))
        lm.openSelected()
        check("a command without Confirm runs at once and hides the launcher",
              ran.map(\.command) == [.sleep] && !launcher.isVisible)

        launcher.show()
        lm.query = "restart"
        lm.openSelected()
        check("Confirm shows one row that asks first", ran.count == 1 && lm.results.count == 1
              && lm.results.first?.title == "Restart your Mac?" && lm.results.first?.subtitle == "↩ restarts, esc cancels"
              && launcher.isVisible, lm.results.map(\.title).joined(separator: ", "))
        lm.cancel()
        check("Esc on the confirmation goes back to the results", lm.query == "restart"
              && lm.results.first?.id == "system:restart" && ran.count == 1 && launcher.isVisible)
        lm.openSelected()
        lm.openSelected()
        check("↩ on the confirmation runs the command", ran.last?.command == .restart && ran.count == 2 && !launcher.isVisible)

        launcher.show()
        lm.query = "restart"
        lm.openSelected()
        lm.query = "restar"
        check("typing leaves the confirmation", lm.confirming == nil && lm.results.first?.id == "system:restart")

        settings[.restart].confirms = false
        lm.query = "restart "
        lm.openSelected()
        check("with Confirm off, restart runs at once", ran.last?.command == .restart && ran.count == 3)

        launcher.show()
        settings[.lock].isOn = false
        lm.query = "lock"
        check("a command that is off is not offered", !lm.results.contains { $0.id == "system:lock" })
        settings[.lock].keyword = "zzlock"
        settings[.lock].isOn = true
        lm.query = "zzlock"
        check("a changed keyword finds the command", lm.results.first?.id == "system:lock")

        lm.query = "eject"
        check("eject lists each disk", lm.results.filter { $0.system?.command == .eject }.map(\.title)
              == ["Eject “Backup”", "Eject “USB Stick”"], lm.results.map(\.title).joined(separator: ", "))
        lm.query = "eject us"
        check("words after eject pick the disk", lm.results.first?.title == "Eject “USB Stick”")
        lm.openSelected()
        check("↩ ejects that disk", ran.last?.disk?.path == "/Volumes/USB Stick")
        launcher.show()
        lm.system.disks = { [] }
        lm.query = "eject"
        check("without disks eject says so", lm.results.first?.title == SystemSource.noDisks
              && !lm.results.contains { $0.id == "system:ejectAll" })

        // S-066: the captures run without asking; the folder falls back when it is gone.
        launcher.show()
        lm.query = "capture"
        check("capture offers Area, Window and Screen",
              Set(lm.results.compactMap(\.system?.command).filter(\.isCapture)) == [.captureArea, .captureWindow, .captureScreen],
              lm.results.map(\.title).joined(separator: ", "))
        lm.query = "capturewindow"
        lm.openSelected()
        check("↩ on Capture Window runs it at once and hides the launcher",
              ran.last?.command == .captureWindow && !launcher.isVisible)
        let picked = NSTemporaryDirectory() + "reach-captures"
        try? FileManager.default.createDirectory(atPath: picked, withIntermediateDirectories: true)
        settings.captureFolder = picked
        check("captures go to the picked folder", settings.captureDestination == picked && !settings.captureFolderMissing)
        try? FileManager.default.removeItem(atPath: picked)
        check("a picked folder that is gone falls back and says so",
              settings.captureDestination != picked && settings.captureFolderMissing, settings.captureDestination)
        settings.captureFolder = nil

        launcher.show()
        lm.runSystem = { _ in false }
        lm.query = "mute"
        lm.openSelected()
        check("a command that fails says so under its row", lm.errors["system:mute"] == "Unable to run “Toggle Mute”."
              && launcher.isVisible)
        launcher.hide()
    }
}

extension SelfTest {
    /// S-020: only running apps after quit, hide and forcequit; Force Quit and
    /// Quit All ask first. Every run goes to a recorder.
    static func checkApps(model: AppModel) async {
        guard let launcher = model.launcher else { return }
        let lm = model.launcherModel
        var ran: [SystemRun] = []
        lm.runSystem = { ran.append($0); return true }
        lm.system.running = { [RunningApp(name: "Mail", pid: 9001, path: "/System/Applications/Mail.app"),
                               RunningApp(name: "Safari", pid: 9002, path: "/Applications/Safari.app")] }
        defer {
            SystemSettings.shared.reset()
            lm.runSystem = { _ in true }
            lm.system.running = { RunningApp.current() }
        }

        launcher.show()
        lm.query = "quit"
        let quits = lm.results.filter { $0.system?.command == .quit }.map(\.title)
        check("quit lists the running apps, last used first", quits == ["Quit Mail", "Quit Safari"],
              lm.results.map(\.title).joined(separator: ", "))
        lm.query = "quit saf"
        check("quit and a name picks the running app", lm.results.first?.title == "Quit Safari"
              && !lm.results.contains { $0.title == "Quit Mail" }, lm.results.map(\.title).joined(separator: ", "))
        lm.query = "quit calculator"
        check("an app that is not running is not offered after quit",
              !lm.results.contains { $0.system?.command == .quit }, lm.results.map(\.title).joined(separator: ", "))
        lm.query = "quit saf"
        lm.openSelected()
        check("↩ quits that app", ran.last?.command == .quit && ran.last?.app == 9002 && !launcher.isVisible)

        launcher.show()
        lm.query = "hide mail"
        lm.openSelected()
        check("hide hides the app", ran.last?.command == .hide && ran.last?.app == 9001)

        launcher.show()
        lm.query = "qui"
        check("part of the keyword offers the command", lm.results.contains { $0.completes == "quit " })

        lm.query = "forcequit safari"
        lm.openSelected()
        check("Force Quit names the app and asks first", lm.results.first?.title == "Force “Safari” to quit?"
              && ran.count == 2 && launcher.isVisible)
        lm.openSelected()
        check("↩ on the confirmation force quits", ran.last?.command == .forceQuit && ran.last?.app == 9002)

        launcher.show()
        lm.query = "quitall"
        lm.openSelected()
        check("quitall asks for confirmation", lm.results.count == 1
              && lm.results.first?.title == "Quit every app but Finder?" && ran.count == 3 && launcher.isVisible)
        lm.cancel()
        check("Esc keeps every app running", ran.count == 3 && lm.results.first?.id == "system:quitAll")
        lm.openSelected()
        lm.openSelected()
        check("↩ on the confirmation quits them", ran.last?.command == .quitAll && ran.count == 4)

        launcher.show()
        lm.system.running = { [] }
        lm.query = "quit"
        check("without running apps quit says so", lm.results.first?.title == "No apps are running")
        launcher.hide()
    }
}
