import SwiftUI
import EditorCore

struct ReviewView: View {
    let model: EditorModel
    let plan: ChangePlan

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                AppIcon(app: plan.target, size: 46)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Set \(plan.target.name) as the default?").font(.title2.bold())
                    Text("\(plan.changes.count) to change · \(plan.alreadySet) already set")
                        .foregroundStyle(.secondary)
                }
            }
            Text("This affects existing and future files for your account, including all names that share each type. macOS may ask for additional confirmation.")
            if plan.overrides > 0 {
                Label(plan.overrides == 1 ? "You’re overriding one recommendation." : "You’re overriding \(plan.overrides) recommendations.", systemImage: "hand.raised")
                    .foregroundStyle(.orange)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    ForEach(AppGroup.group(plan.changes)) { group in
                        Section {
                            ForEach(group.rows) { row in
                                HStack(alignment: .firstTextBaseline) {
                                    Text(row.title).frame(width: 150, alignment: .leading)
                                    Text(row.aliases).font(.system(.callout, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    if row.recommendation != nil { Image(systemName: "hand.raised").foregroundStyle(.orange) }
                                }
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                Divider()
                            }
                        } header: {
                            HStack {
                                AppIcon(app: group.app, size: 21)
                                Text(group.name).fontWeight(.semibold)
                                Spacer()
                                Text("\(group.rows.count)").foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color(nsColor: .windowBackgroundColor))
                        }
                    }
                }
            }
            .frame(height: 265).background(.background).clipShape(RoundedRectangle(cornerRadius: 9))
            HStack {
                Spacer()
                Button("Cancel") { model.panel = nil }.keyboardShortcut(.cancelAction)
                Button("Change Defaults") { model.confirm(plan) }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }.padding(24).frame(width: 536)
    }
}

struct ApplyingView: View {
    let model: EditorModel
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Updating defaults").font(.title2.bold())
            let total = model.total
            ProgressView(value: Double(min(model.progress, total)), total: Double(max(total, 1)))
            Text("\(model.currentName) · \(model.progress) of \(total) checked").foregroundStyle(.secondary)
            HStack {
                Text("Stopping keeps completed changes.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Stop") { model.changeTask?.cancel() }
            }
        }.padding(24).frame(width: 410)
    }
}

struct ReportView: View {
    let model: EditorModel
    let report: ChangeResult
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(report.remaining == 0 ? "Finished checking defaults" : "Update stopped").font(.title2.bold())
            Text("Verified \(report.verified) of \(report.plan.changes.count) changes to \(report.plan.target.name).")
            if report.remaining > 0 { Text("\(report.remaining) left unprocessed.").foregroundStyle(.secondary) }
            if !report.errors.isEmpty {
                Text("\(report.errors.count) could not be verified").font(.headline)
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(report.plan.changes) { row in
                            if let error = report.errors[row.id] {
                                Text(row.title + " · " + row.aliases).fontWeight(.medium)
                                Text(error).foregroundStyle(.secondary)
                                Divider()
                            }
                        }
                    }.textSelection(.enabled)
                }.frame(maxHeight: 230)
            }
            HStack {
                Spacer()
                Button("Done") { model.panel = nil }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 470)
    }
}
