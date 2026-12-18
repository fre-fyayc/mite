import AppKit

/// `MiteMenu --snapshot-settings <folder>` writes every Settings tab in light and dark mode as PNG files, then quits.
/// It reads the real config file but changes nothing. Used to review the layout without clicking through the app.
enum SettingsSnapshot {
    static func run(to folder: URL) {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let controller = SettingsWindowController()
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            controller.window?.appearance = NSAppearance(named: name)
            for tab in SettingsTab.allCases {
                controller.show(projects: [], services: [], tab: tab)
                RunLoop.current.run(until: Date().addingTimeInterval(0.6))
                guard let frameView = controller.window?.contentView?.superview else { continue }
                frameView.layoutSubtreeIfNeeded()
                guard let rep = frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds) else { continue }
                frameView.cacheDisplay(in: frameView.bounds, to: rep)
                let file = folder.appendingPathComponent("settings-\(tab.title.lowercased().replacingOccurrences(of: " ", with: "-"))-\(mode).png")
                try? rep.representation(using: .png, properties: [:])?.write(to: file)
                let size = controller.window?.frame.size ?? .zero
                print("\(file.lastPathComponent) \(Int(size.width))×\(Int(size.height)) title=\(controller.window?.title ?? "")")
            }
        }
        exit(0)
    }
}
