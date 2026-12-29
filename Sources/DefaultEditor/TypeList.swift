import SwiftUI
import EditorCore

extension FileCategory {
    var color: Color {
        switch self {
        case .text: .blue
        case .code: .indigo
        case .web: .teal
        case .scripts: .orange
        case .data: .purple
        case .config: .gray
        case .build: .brown
        case .docs: .pink
        }
    }
}

struct TypeList: View {
    let model: EditorModel
    let groups: [AppGroup]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.rows) { row in
                            TypeRow(row: row, selected: Binding(
                                get: { model.selected.contains(row.id) },
                                set: { model.set([row], selected: $0) }
                            ))
                            Divider().padding(.leading, 55)
                        }
                    } header: {
                        groupHeader(group)
                    }
                }
            }
        }
    }

    private func groupHeader(_ group: AppGroup) -> some View {
        let selected = group.rows.filter { model.selected.contains($0.id) }.count
        return HStack(spacing: 9) {
            AppIcon(app: group.app, size: 27)
            Text(group.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
            Text("\(group.rows.count) \(model.scope == .unavailable ? "unavailable" : group.rows.count == 1 ? "file type" : "file types")")
                .foregroundStyle(.secondary).font(.callout)
            Spacer()
            if model.scope != .unavailable {
                Text("\(selected) selected").font(.callout).foregroundStyle(.secondary).monospacedDigit()
                Button(selected == group.rows.count ? "Clear Group" : "Select Group") {
                    model.set(group.rows, selected: selected != group.rows.count)
                }.controlSize(.small)
            }
        }
        .padding(.horizontal, 22).frame(height: 45)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .bottom) { Divider() }

    }
}

struct TypeRow: View {
    let row: FileType
    @Binding var selected: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            if row.unavailable == nil {
                Toggle(isOn: $selected) { Text(row.title + " " + row.aliases) }
                    .toggleStyle(.checkbox).labelsHidden()
            } else {
                Image(systemName: "minus.circle").foregroundStyle(.secondary)
            }
            let kind = FileCategory.allCases.first(where: { row.categories.contains($0) }) ?? .text
            Image(systemName: kind.symbol).foregroundStyle(kind.color).font(.system(size: 14, weight: .medium))
                .frame(width: 20).help(kind.rawValue)
            Text(row.title).fontWeight(.medium).frame(width: 152, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                Text(row.aliases).font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                if let reason = row.unavailable {
                    Text(reason).font(.callout).foregroundStyle(.secondary)
                } else if let reason = row.recommendation {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Image(systemName: "hand.raised")
                        Text(selected ? "Overriding recommendation" : "Keep current app").fontWeight(.medium)
                    }
                    .foregroundStyle(.orange).font(.callout)
                    Text(reason).font(.callout).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: 24)
        .padding(.horizontal, 23).padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture { if row.unavailable == nil { selected.toggle() } }
        .help(row.contentType?.identifier ?? row.aliases)
    }
}
