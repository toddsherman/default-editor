import AppKit
import SwiftUI
import EditorCore

@main
struct DefaultEditor: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = EditorModel()

    var body: some Scene {
        Window("Default Editor", id: "main") {
            MainView(model: model)
                .frame(minWidth: 854, minHeight: 566)
                .task { await model.reload() }
        }
        .defaultSize(width: 990, height: 704)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(after: .toolbar) {
                Button("Refresh Defaults") { Task { await model.reload() } }
                    .keyboardShortcut("r").disabled(model.busy)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

enum Scope: Hashable {
    case all, keep, unavailable, app(String)
}

enum Panel: Identifiable {
    case review(ChangePlan), applying, report(ChangeResult)
    var id: Int {
        switch self {
        case .review: 0
        case .applying: 1
        case .report: 2
        }
    }
}

@MainActor @Observable
final class EditorModel {
    var inventory = Inventory(rows: [], editors: [])
    var selected = Set<String>()
    var target: Application?
    private(set) var scope = Scope.all
    var query = ""
    var category: FileCategory?
    var loading = false
    var panel: Panel?
    var failure: String?
    var total = 0
    var progress = 0
    var currentName = ""
    var changeTask: Task<Void, Never>?
    var busy: Bool { loading || panel != nil || changeTask != nil }

    // Within one tab, search and category filters can temporarily hide checked rows.
    // Use the same visible subset for the footer, review and ensuing writes.
    var visibleSelection: Set<String> {
        selected.intersection(visible.lazy.map(\.id))
    }

    var plan: ChangePlan? {
        target.map { ChangePlan(inventory: inventory, selected: visibleSelection, target: $0) }
    }

    var heading: String {
        switch scope {
        case .all: "All File Types"
        case .keep: "Suggested to Keep"
        case .unavailable: "Unavailable"
        case .app(let id): inventory.groups.first { $0.id == id }?.name ?? "All File Types"
        }
    }

    var visible: [FileType] {
        let rows: [FileType]
        switch scope {
        case .all: rows = inventory.available
        case .keep: rows = inventory.available.filter { !inventory.recommended.contains($0.id) }
        case .unavailable: rows = inventory.unavailable
        case .app(let id): rows = inventory.groups.first { $0.id == id }?.rows ?? []
        }
        return rows.filter { row in
            if let category, !row.categories.contains(category) { return false }
            return query.isEmpty || row.matches(query)
        }
    }

    var unavailableMatches: Int {
        guard scope == .all, !query.isEmpty else { return 0 }
        return inventory.unavailable.filter { $0.matches(query) }.count
    }

    var filtered: Bool { scope != .all || !query.isEmpty || category != nil }

    func selectScope(_ next: Scope, keepingSearch: Bool = false) {
        if scope != next {
            selected.removeAll()
            scope = next
        }
        if !keepingSearch { query = "" }
        category = nil
    }

    func set(_ rows: [FileType], selected value: Bool) {
        let ids = rows.filter { $0.unavailable == nil }.map(\.id)
        if value { selected.formUnion(ids) } else { selected.subtract(ids) }
    }

    func reset(_ rows: [FileType]) {
        let ids = Set(rows.map(\.id))
        selected.subtract(ids)
        selected.formUnion(inventory.recommended.intersection(ids))
    }

    func reload() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let fresh = try await Task.detached(priority: .userInitiated) { try Inventory.scan() }.value
            if inventory.available.isEmpty && scope == .all {
                selected = fresh.recommended
            } else {
                // A refresh must never undo a tab reset or select new types silently.
                selected.formIntersection(fresh.all)
                selected.subtract(inventory.recommended.subtracting(fresh.recommended))
            }
            inventory = fresh
            if case .app(let id) = scope, !fresh.groups.contains(where: { $0.id == id }) {
                selectScope(.all)
            }
        } catch {
            failure = "Could not read file types. \(error.localizedDescription)"
        }
    }

    func browse() {
        let picker = NSOpenPanel()
        picker.title = "Choose an Editor"
        picker.allowedContentTypes = [.applicationBundle]
        picker.directoryURL = URL(fileURLWithPath: "/Applications")
        picker.prompt = "Choose"
        guard picker.runModal() == .OK, let url = picker.url else { return }
        guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier,
              id != Bundle.main.bundleIdentifier, bundle.executableURL != nil else {
            failure = "Choose another installed application that can edit text files."
            return
        }
        target = Application(url: url, bundleID: id)
    }

    func confirm(_ reviewed: ChangePlan, handler: any DefaultHandler = MacHandler()) {
        guard case .review(let pending) = panel, pending.id == reviewed.id, changeTask == nil else { return }
        guard Bundle(url: reviewed.target.url)?.bundleIdentifier == reviewed.target.id,
              FileManager.default.fileExists(atPath: reviewed.target.url.path) else {
            panel = nil
            failure = "The chosen app is no longer available. Refresh and choose an editor again."
            return
        }
        total = reviewed.changes.count
        progress = 0
        currentName = ""
        panel = .applying
        changeTask = Task {
            let report = await reviewed.apply(using: handler) { index, row in
                self.progress = index
                self.currentName = row.title
            }
            progress = total
            await reload()
            changeTask = nil
            panel = .report(report)
        }
    }
}
