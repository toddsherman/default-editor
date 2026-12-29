import Foundation
import AppKit
import UniformTypeIdentifiers
import Testing
@testable import EditorCore
@testable import DefaultEditor

@MainActor
final class FakeHandler: DefaultHandler {
    var defaults = [UTType: Application]()
    var requests = [UTType]()
    var denied: UTType?
    var ignored: UTType?
    func assign(_ target: Application, to type: UTType) async throws {
        requests.append(type)
        if type == denied { throw CocoaError(.userCancelled) }
        if type != ignored { defaults[type] = target }
    }
    func current(_ type: UTType) -> Application? { defaults[type] }
}

@Suite @MainActor struct ChangeTests {
    let rows = [makeRow("html", .html, chrome, .web), makeRow("json", .json),
                makeRow("swift", .swiftSource, xcode), makeRow("js", .javaScript, editor),
                makeRow("ts", .movie)]
    var inventory: Inventory { Inventory(rows: rows, editors: [editor]) }

    @Test func switchingTabsAlwaysStartsWithNoCheckedTypes() {
        let model = EditorModel()
        model.inventory = inventory
        model.target = editor
        model.reset(model.visible)
        #expect(model.selected == [UTType.json.identifier, UTType.javaScript.identifier])
        for scope in [Scope.keep, .app(xcode.id), .app(chrome.id), .app("none"), .unavailable, .all] {
            model.selectScope(scope)
            #expect(model.selected.isEmpty)
            #expect(model.plan?.changes.isEmpty == true)
            #expect(model.target == editor)
            model.set(model.visible, selected: true)
            if scope == .unavailable {
                #expect(model.selected.isEmpty)
            } else {
                #expect(model.selected == Set(model.visible.map(\.id)))
            }
        }
        model.reset(model.visible)
        #expect(model.selected == inventory.recommended)
    }

    @Test func searchLimitsReviewAndDoesNotModifyFrozenPlan() throws {
        let model = EditorModel()
        model.inventory = inventory
        model.selected = inventory.all
        model.target = editor
        model.query = "Swift"
        #expect(model.visible.map(\.title) == ["swift"])
        let review = try #require(model.plan)
        #expect(review.changes.map(\.id) == [UTType.swiftSource.identifier])
        #expect(review.alreadySet == 0)
        #expect(review.overrides == 1)
        model.set(model.visible, selected: false)
        #expect(review.changes.count == 1)
        #expect(model.plan?.changes.isEmpty == true)
        model.query = "no matches"
        #expect(model.plan?.changes.isEmpty == true)
        model.query = ""
        #expect(model.plan?.changes.count == 2)
    }

    @Test func xcodeWebSelectionOnlyAppliesToTheFourCheckedTypes() async throws {
        let web = [makeRow("js", .javaScript, xcode, .web), makeRow("html", .html, xcode, .web),
                   makeRow("css", try #require(UTType(filenameExtension: "css")), xcode, .web),
                   makeRow("tsx", try #require(UTType(filenameExtension: "tsx")), xcode, .web)]
        let other = [makeRow("swift", .swiftSource, xcode), makeRow("json", .json, editor)]
        let model = EditorModel()
        model.inventory = Inventory(rows: web + other, editors: [editor, xcode])
        model.selected = model.inventory.all
        model.selectScope(.app(xcode.id))
        #expect(model.selected.isEmpty)
        model.set(model.visible, selected: true)
        model.category = .web
        model.target = xcode
        #expect(model.visibleSelection.count == 4)
        #expect(model.plan?.alreadySet == 4)
        #expect(model.plan?.changes.isEmpty == true)

        model.target = editor
        let review = try #require(model.plan)
        #expect(review.changes.map(\.id) == web.map(\.id))
        #expect(review.alreadySet == 0)
        let mock = FakeHandler()
        for row in web + other {
            let type = try #require(row.contentType)
            mock.defaults[type] = row.current
        }
        let report = await review.apply(using: mock) { _, _ in }
        #expect(mock.requests == web.compactMap(\.contentType))
        #expect(report.verified == 4)
        model.set(model.visible, selected: false)
        #expect(model.visibleSelection.isEmpty)
        #expect(model.plan?.changes.isEmpty == true)
    }

    @Test func recommendedChangesSkipExistingAndBlockedTypes() async {
        let mock = FakeHandler()
        let plan = ChangePlan(inventory: inventory, selected: inventory.recommended.union([rows[4].id]), target: editor)
        #expect(plan.alreadySet == 1)
        #expect(plan.overrides == 0)
        #expect(mock.requests.isEmpty)
        let report = await plan.apply(using: mock) { _, _ in }
        #expect(mock.requests == [.json])
        #expect(report.verified == 1)
        #expect(report.errors.isEmpty)
        #expect(report.remaining == 0)
    }

    @Test func mixedResultsAreVerifiedSeparately() async {
        let mock = FakeHandler()
        mock.defaults = [.html: chrome, .swiftSource: xcode]
        mock.denied = .html
        mock.ignored = .json
        let plan = ChangePlan(inventory: inventory, selected: inventory.all, target: editor)
        let report = await plan.apply(using: mock) { _, _ in }
        #expect(mock.requests == [.html, .json, .swiftSource])
        #expect(report.verified == 1)
        #expect(report.errors.count == 2)
        #expect(report.remaining == 0)
    }

    @Test func respectsInterveningChanges() async {
        let mock = FakeHandler()
        mock.defaults = [.html: xcode, .swiftSource: editor]
        let plan = ChangePlan(inventory: inventory, selected: inventory.all, target: editor)
        let report = await plan.apply(using: mock) { _, _ in }
        #expect(mock.requests == [.json])
        #expect(report.verified == 2)
        #expect(report.errors[UTType.html.identifier] != nil)
    }

    @Test func stopLeavesRemainingTypesUntouched() async {
        let mock = FakeHandler()
        mock.defaults = [.html: chrome, .swiftSource: xcode]
        let plan = ChangePlan(inventory: inventory, selected: inventory.all, target: editor)
        let report = await Task {
            await plan.apply(using: mock) { _, _ in withUnsafeCurrentTask { $0?.cancel() } }
        }.value
        #expect(mock.requests == [.html])
        #expect(report.remaining == 2)
    }

    @Test func cancelledOrStaleSheetCannotStartAnUpdate() {
        let model = EditorModel()
        let mock = FakeHandler()
        let plan = ChangePlan(inventory: inventory, selected: inventory.all, target: editor)
        model.panel = .review(plan)
        model.panel = nil
        model.confirm(plan, handler: mock)
        #expect(model.changeTask == nil)
        #expect(model.failure == nil)
        model.panel = .review(ChangePlan(inventory: inventory, selected: inventory.recommended, target: editor))
        model.confirm(plan, handler: mock)
        #expect(model.changeTask == nil)
        #expect(model.failure == nil)
        #expect(mock.requests.isEmpty)
    }

    @Test func returningToAllAfterTabSwitchStaysEmptyOnRefresh() async {
        let model = EditorModel()
        await model.reload()
        model.selectScope(.keep)
        model.selectScope(.all)
        await model.reload()
        #expect(model.failure == nil)
        #expect(model.selected.isEmpty)
        model.reset(model.visible)
        #expect(model.selected == model.inventory.recommended)
    }

    @Test func unavailableLinkKeepsSearchButResetsSelection() {
        let model = EditorModel()
        model.inventory = inventory
        model.selected = inventory.all
        model.target = editor
        model.query = ".ts"
        model.category = .web
        model.selectScope(.unavailable, keepingSearch: true)
        #expect(model.query == ".ts")
        #expect(model.category == nil)
        #expect(model.selected.isEmpty)
        #expect(model.plan?.changes.isEmpty == true)
        model.selectScope(.all)
        #expect(model.query.isEmpty)
        #expect(model.selected.isEmpty)
    }

    @Test func confirmedPlanReachesReportUsingSimulatedWrites() async throws {
        let model = EditorModel()
        let mock = FakeHandler()
        let textEditID = "com.apple.TextEdit"
        let url = try #require(NSWorkspace.shared.urlForApplication(withBundleIdentifier: textEditID))
        let app = Application(url: url, bundleID: textEditID)
        let review = ChangePlan(inventory: inventory, selected: [UTType.json.identifier], target: app)
        model.panel = .review(review)
        model.confirm(review, handler: mock)
        let task = try #require(model.changeTask)
        await task.value
        #expect(mock.requests == [.json])
        #expect(mock.defaults[.json] == app)
        guard case .report(let report) = model.panel else {
            Issue.record("Expected a report after verification")
            return
        }
        #expect(report.verified == 1)
        #expect(model.failure == nil)
    }

    @Test func launchAndRefreshUseTheScanAndRespectOverrides() async throws {
        let model = EditorModel()
        await model.reload()
        #expect(model.failure == nil)
        #expect(model.selected == model.inventory.recommended)
        let id = try #require(model.selected.first)
        model.selected.remove(id)
        await model.reload()
        #expect(!model.selected.contains(id))
    }
}
