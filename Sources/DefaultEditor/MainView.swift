import AppKit
import SwiftUI
import EditorCore

struct MainView: View {
    @Bindable var model: EditorModel
    @FocusState private var searching: Bool

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(model: model)
                .frame(width: 224)
                .background(.regularMaterial)
            Divider()
            VStack(spacing: 0) {
                header
                let rows = model.visible
                let groups = AppGroup.group(rows)
                if model.scope != .unavailable {
                    selectionBar(rows)
                    if model.unavailableMatches > 0 {
                        HStack {
                            Button("Also found \(model.unavailableMatches) unavailable · Show reasons") {
                                model.scope = .unavailable
                                model.category = nil
                            }.buttonStyle(.link)
                            Spacer()
                        }.padding(.horizontal, 22).padding(.bottom, 12)
                    }
                } else {
                    Text("macOS can’t target these names as separate text types. They’re excluded from changes.")
                        .font(.callout).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 22).padding(.bottom, 14)
                }
                Divider()
                if model.loading {
                    ProgressView("Reading file defaults…").frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if rows.isEmpty {
                    ContentUnavailableView {
                        Label("No Matching Types", systemImage: "doc.text.magnifyingglass")
                    } description: {
                        Text("Try another name, extension or application.")
                    } actions: {
                        Button("Show All Types") { model.selectScope(.all) }
                    }
                } else {
                    TypeList(model: model, groups: groups)
                        .id(ScrollKey(scope: model.scope, search: model.query, category: model.category))
                }
                Divider()
                footer
            }
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .ignoresSafeArea(.container, edges: .top)
        .disabled(model.loading || model.changeTask != nil)
        .sheet(item: $model.panel) { panel in
            switch panel {
            case .review(let plan): ReviewView(model: model, plan: plan)
            case .applying: ApplyingView(model: model).interactiveDismissDisabled()
            case .report(let report): ReportView(model: model, report: report)
            }
        }
        .alert("Default Editor", isPresented: Binding(get: { model.failure != nil }, set: { if !$0 { model.failure = nil } })) {
            Button("OK") { model.failure = nil }
        } message: {
            Text(model.failure ?? "")
        }
        .background(Button("Find") { searching = true }.keyboardShortcut("f").hidden())
    }

    private var header: some View {
        HStack(spacing: 14) {
            Text(model.heading).font(.system(size: 23, weight: .bold)).lineLimit(1)
                .minimumScaleFactor(0.78)
            Spacer(minLength: 0)
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search types or apps", text: $model.query)
                    .textFieldStyle(.plain)
                    .focused($searching)
                    .onExitCommand { model.query = ""; searching = false }
                if !model.query.isEmpty {
                    Button { model.query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }.buttonStyle(.plain).accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 10).frame(width: 200, height: 30)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            Button { Task { await model.reload() } } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 15, weight: .medium)).frame(width: 22, height: 26)
            }.buttonStyle(.plain).help("Refresh defaults and installed editors (⌘R)").accessibilityLabel("Refresh")
        }
        .padding(.horizontal, 22).padding(.top, 24).padding(.bottom, 15)
    }

    private func selectionBar(_ rows: [FileType]) -> some View {
        HStack(spacing: 14) {
            Menu {
                Button("All Categories") { model.category = nil }
                Divider()
                ForEach(FileCategory.allCases, id: \.self) { category in
                    Button { model.category = category } label: { Label(category.rawValue, systemImage: category.symbol) }
                }
            } label: {
                Label(model.category?.rawValue ?? "All Categories", systemImage: "line.3.horizontal.decrease.circle")
            }
            .fixedSize()
            if model.filtered {
                Text("\(rows.count) shown").font(.callout).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(model.filtered ? "Select Shown" : "Select All") { model.set(rows, selected: true) }
            Button("Clear") { model.set(rows, selected: false) }.help("Deselect all visible types")
            Divider().frame(height: 14)
            Button { model.reset(rows) } label: { Label("Recommended", systemImage: "wand.and.stars") }
                .help("Restore the recommended selection for visible types")
        }
        .buttonStyle(.link)
        .padding(.horizontal, 22).padding(.bottom, 16)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(model.selected.count) of \(model.inventory.available.count) selected")
                    .font(.headline).monospacedDigit()
                let outside = model.filtered ? model.selected.subtracting(model.visible.map(\.id)).count : 0
                if outside > 0 {
                    HStack(spacing: 6) {
                        Text("\(outside) outside this view").foregroundStyle(.secondary)
                        if model.scope != .unavailable {
                            Button("Clear others") { model.clearOutsideView() }
                                .buttonStyle(.link).help("Deselect types outside the current view")
                        }
                    }.font(.caption)
                } else if let plan = model.plan {
                    Text("\(plan.changes.count) to change · \(plan.alreadySet) already set")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Review changes before applying").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            Text("Open with").foregroundStyle(.secondary)
            Menu {
                ForEach(model.inventory.editors) { app in
                    Button { model.target = app } label: {
                        Label { Text(app.name) } icon: { AppIcon(app: app, size: 16) }
                    }
                }
                Divider()
                Button("Other Application…") { model.browse() }
            } label: {
                HStack(spacing: 7) {
                    if let app = model.target { AppIcon(app: app, size: 20) }
                    Text(model.target?.name ?? "Choose Application…").lineLimit(1)
                    Spacer(minLength: 2)
                }
            }
            .frame(width: 192).controlSize(.large)
            Button("OK") {
                if let plan = model.plan, !plan.changes.isEmpty { model.panel = .review(plan) }
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(model.plan?.changes.isEmpty ?? true)
            .frame(minWidth: 58)
        }
        .padding(.horizontal, 22).frame(height: 72)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

private struct ScrollKey: Hashable {
    let scope: Scope
    let search: String
    let category: FileCategory?
}

struct AppIcon: View {
    let app: Application?
    let size: CGFloat
    var body: some View {
        Group {
            if let app {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                    .resizable().interpolation(.high)
            } else {
                Image(systemName: "questionmark.app.dashed").resizable()
                    .foregroundStyle(.secondary).padding(2)
            }
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}

private struct Sidebar: View {
    let model: EditorModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 36, height: 36)
                Text("Default Editor").font(.system(size: 17, weight: .semibold))
            }
            .padding(.leading, 16).padding(.top, 40).padding(.bottom, 21)
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    choice(.all, "All File Types", model.inventory.available.count, symbol: "doc.on.doc")
                    choice(.keep, "Suggested to Keep", model.inventory.available.count - model.inventory.recommended.count,
                           symbol: "hand.raised")
                    choice(.unavailable, "Unavailable", model.inventory.unavailable.count, symbol: "minus.circle")
                    Divider().padding(.horizontal, 9).padding(.vertical, 10)
                    Text("Current Application").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                        .padding(.leading, 11).padding(.bottom, 4)
                    ForEach(model.inventory.groups) { group in
                        choice(.app(group.id), group.name, group.rows.count, app: group.app)
                    }
                }.padding(.horizontal, 10).padding(.bottom, 12)
            }
            Spacer(minLength: 0)
            Divider()
            let count = model.inventory.groups.filter { $0.app != nil }.count
            Text("\(count) applications · \(model.inventory.available.count) types")
                .font(.callout).foregroundStyle(.secondary).padding(.horizontal, 20).frame(height: 46)
        }
    }

    func choice(_ scope: Scope, _ name: String, _ count: Int, symbol: String? = nil, app: Application? = nil) -> some View {
        let active = model.scope == scope
        return Button { model.selectScope(scope) } label: {
            HStack(spacing: 8) {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                        .foregroundStyle(active ? .white : Color.accentColor).frame(width: 22)
                } else {
                    AppIcon(app: app, size: 22)
                }
                Text(name).lineLimit(2).multilineTextAlignment(.leading).fontWeight(active ? .semibold : .regular)
                Spacer(minLength: 0)
                Text("\(count)").monospacedDigit().font(.callout)
                    .foregroundStyle(active ? Color.white.opacity(0.92) : .secondary)
            }
            .foregroundStyle(active ? Color.white : .primary)
            .padding(.horizontal, 10).padding(.vertical, 6).frame(minHeight: 34)
            .background(active ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(active ? [.isSelected] : [])
        .help("\(name) · \(count)\(scope == .unavailable ? " unavailable names" : count == 1 ? " file type" : " file types")")
    }
}
