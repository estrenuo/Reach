import Foundation

/// Screenshots by keyword (S-066): the `screencapture` flags, the file name,
/// and the folder. Every capture is saved as a file and copied to the clipboard.
public enum ScreenCapture {
    /// The flags for `/usr/sbin/screencapture` that save `command`'s capture
    /// to `path`. Nil for a command that is not a capture.
    public static func arguments(for command: SystemCommand, path: String) -> [String]? {
        switch command {
        case .captureArea: ["-i", "-s", path]
        case .captureWindow: ["-i", "-w", path]
        case .captureScreen: [path]
        default: nil
        }
    }

    /// "Screenshot 2026-12-14 at 10.12.30.png", as macOS names them. A name
    /// that `exists` gets " 2", " 3" and on before the extension.
    public static func fileName(at date: Date, timeZone: TimeZone = .current, exists: (String) -> Bool) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = timeZone
        format.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let base = "Screenshot \(format.string(from: date))"
        var name = base + ".png"
        var number = 2
        while exists(name) {
            name = "\(base) \(number).png"
            number += 1
        }
        return name
    }

    /// Where captures go: the folder picked in Settings while it exists, else
    /// the macOS screenshot location while it exists, else the Desktop.
    public static func folder(saved: String?, macOS: String?, home: String, isFolder: (String) -> Bool) -> String {
        let candidates = [saved, macOS.map { ($0 as NSString).expandingTildeInPath }]
        return candidates.compactMap { $0 }.first { !$0.isEmpty && isFolder($0) } ?? home + "/Desktop"
    }
}
