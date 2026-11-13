import AppKit
import ApplicationServices

final class Paster {
    private let monitor: ClipboardMonitor
    /// App that was frontmost before we showed our menu.
    var previousApp: NSRunningApplication?

    init(monitor: ClipboardMonitor) { self.monitor = monitor }

    static func requestAccessibilityIfNeeded() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    func paste(_ item: ClipItem, store: HistoryStore) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.kind {
        case .text:
            pb.setString(item.text ?? "", forType: .string)
            store.addText(item.text ?? "") // move to top
        case .image:
            guard let url = store.imageURL(for: item), let data = try? Data(contentsOf: url) else { return }
            pb.setData(data, forType: .png)
            if let tiff = NSImage(data: data)?.tiffRepresentation { pb.setData(tiff, forType: .tiff) }
            store.addImage(pngData: data)
        }
        monitor.ignoreCurrentChange()

        guard AXIsProcessTrusted() else { return } // copy-only fallback
        let target = previousApp
        previousApp = nil
        target?.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { Self.sendCmdV() }
    }

    private static func sendCmdV() {
        let src = CGEventSource(stateID: .combinedSessionState)
        let vKey: CGKeyCode = 9
        let down = CGEvent(keyboardEventSource: src, virtualKey: vKey, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: vKey, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
