import Foundation
import Testing
@testable import ReachKit

@Test("capture finds Area, Window and Screen; each has its own keyword")
func screenCaptureMatch() {
    let found = SystemCommands.matches("capture", in: SystemCommandSetting.standard).map(\.setting.command)
    #expect(Set(found) == [.captureArea, .captureWindow, .captureScreen])
    #expect(SystemCommands.matches("capture win", in: SystemCommandSetting.standard).first?.setting.command == .captureWindow)
    #expect(SystemCommands.matches("capturearea", in: SystemCommandSetting.standard).first?.setting.command == .captureArea)
    #expect(SystemCommand.allCases.filter(\.isCapture).allSatisfy { !$0.canConfirm && !$0.takesTarget })
}

@Test("The screencapture flags save to the path; other commands have none")
func screenCaptureArguments() {
    #expect(ScreenCapture.arguments(for: .captureArea, path: "/tmp/a.png") == ["-i", "-s", "/tmp/a.png"])
    #expect(ScreenCapture.arguments(for: .captureWindow, path: "/tmp/a.png") == ["-i", "-w", "/tmp/a.png"])
    #expect(ScreenCapture.arguments(for: .captureScreen, path: "/tmp/a.png") == ["/tmp/a.png"])
    #expect(ScreenCapture.arguments(for: .lock, path: "/tmp/a.png") == nil)
}

@Test("File names follow macOS; a name that exists gets a number")
func screenCaptureFileName() {
    let date = Date(timeIntervalSince1970: 1_797_240_750) // 2026-12-14 09:32:30 UTC
    let utc = TimeZone(identifier: "UTC")!
    #expect(ScreenCapture.fileName(at: date, timeZone: utc) { _ in false } == "Screenshot 2026-12-14 at 09.32.30.png")
    let taken: Set = ["Screenshot 2026-12-14 at 09.32.30.png", "Screenshot 2026-12-14 at 09.32.30 2.png"]
    #expect(ScreenCapture.fileName(at: date, timeZone: utc) { taken.contains($0) } == "Screenshot 2026-12-14 at 09.32.30 3.png")
}

@Test("The picked folder wins while it exists, then the macOS location, then the Desktop")
func screenCaptureFolder() {
    let exists: (String) -> Bool = { ["/Users/me/Shots", "/Users/me/Pictures"].contains($0) }
    #expect(ScreenCapture.folder(saved: "/Users/me/Shots", macOS: "/Users/me/Pictures", home: "/Users/me", isFolder: exists) == "/Users/me/Shots")
    #expect(ScreenCapture.folder(saved: "/Volumes/Gone", macOS: "/Users/me/Pictures", home: "/Users/me", isFolder: exists) == "/Users/me/Pictures")
    #expect(ScreenCapture.folder(saved: nil, macOS: nil, home: "/Users/me", isFolder: exists) == "/Users/me/Desktop")
    #expect(ScreenCapture.folder(saved: "", macOS: "/Gone", home: "/Users/me", isFolder: exists) == "/Users/me/Desktop")
}
