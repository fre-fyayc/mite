import AppKit

/// `MiteMenu --snapshot-settings <folder>` writes Settings in light and dark mode as PNG files, then quits.
/// It uses sample pairs in `<folder>/config-*`, never the real config file. Used to review the layout.
enum SettingsSnapshot {
    private static let projects = [
        MiteProject(id: 101, name: "Website", customerName: "Acme"),
        MiteProject(id: 102, name: "Support", customerName: "Acme"),
        MiteProject(id: 103, name: "Internal", customerName: nil),
        MiteProject(id: 104, name: "Shop", customerName: "Globex"),
    ]
    private static let services = [
        MiteService(id: 10, name: "Consulting"),
        MiteService(id: 11, name: "Development"),
        MiteService(id: 12, name: "Meetings"),
    ]
    private static let samplePairs = [
        FavoritePair(label: "Acme — Development", projectId: 101, serviceId: 11),
        FavoritePair(label: "Acme Support — Consulting with a very long name that does not fit", projectId: 102, serviceId: 10),
        FavoritePair(label: "Old Project — Meetings", projectId: 999, serviceId: 12),
    ]

    /// Pairs for the README screenshots: what a real list looks like, without the edge cases above.
    private static let readmePairs = [
        FavoritePair(label: "Acme — Development", projectId: 101, serviceId: 11),
        FavoritePair(label: "Acme Support — Consulting", projectId: 102, serviceId: 10),
        FavoritePair(label: "Globex — Development", projectId: 104, serviceId: 11),
        FavoritePair(label: "Internal — Meetings", projectId: 103, serviceId: 12),
    ]

    private struct Scenario {
        var name: String
        var config: AppConfig
        var catalog: Bool
        var tabs: [SettingsTab]
        var popover = false
    }

    static func run(to folder: URL) {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let sample = AppConfig(account: "demo", pairs: samplePairs, roundUpMinutes: 15, standardMinutes: 480, differenceProjectId: 101, differenceServiceId: 11, timesProjectId: 102, timesServiceId: 10)
        let scenarios = [
            Scenario(name: "", config: sample, catalog: true, tabs: SettingsTab.allCases),
            Scenario(name: "-empty", config: AppConfig(account: "demo", pairs: []), catalog: true, tabs: [.pairs]),
            Scenario(name: "-not-connected", config: AppConfig(account: "", pairs: []), catalog: false, tabs: [.pairs]),
            Scenario(name: "-add", config: sample, catalog: true, tabs: [.pairs], popover: true),
            Scenario(
                name: "-readme",
                config: AppConfig(account: "demo", pairs: readmePairs, roundUpMinutes: 15, standardMinutes: 480, differenceProjectId: 103, differenceServiceId: 12, timesProjectId: 103, timesServiceId: 12),
                catalog: true,
                tabs: [.pairs, .workingTime]
            ),
        ]
        for scenario in scenarios {
            let directory = folder.appendingPathComponent("config\(scenario.name)")
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            FavoritesStore.directoryOverride = directory
            try? FavoritesStore.save(scenario.config)
            let controller = SettingsWindowController()
            for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
                controller.window?.appearance = NSAppearance(named: name)
                for tab in scenario.tabs {
                    controller.show(
                        projects: scenario.catalog ? projects : [],
                        services: scenario.catalog ? services : [],
                        tab: tab
                    )
                    RunLoop.current.run(until: Date().addingTimeInterval(0.6))
                    let base = "settings-\(tab.title.lowercased().replacingOccurrences(of: " ", with: "-"))\(scenario.name)-\(mode)"
                    write(controller.window?.contentView?.superview, to: folder.appendingPathComponent(base + ".png"))
                    if scenario.popover {
                        controller.pairsPane.showAddPopoverForSnapshot()
                        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
                        write(controller.pairsPane.popoverViewForSnapshot, to: folder.appendingPathComponent(base + "-popover.png"))
                    }
                }
            }
            controller.close()
        }
        exit(0)
    }

    private static func write(_ view: NSView?, to file: URL) {
        guard let view else {
            print("missing \(file.lastPathComponent)")
            return
        }
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: file)
        print("\(file.lastPathComponent) \(Int(view.bounds.width))×\(Int(view.bounds.height))")
    }
}
