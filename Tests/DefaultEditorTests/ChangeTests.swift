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

    @Test func individualAndGroupOverrides() {
        let model = EditorModel()
        model.inventory = inventory
        model.reset(model.visible)
        #expect(model.selected == [UTType.json.identifier, UTType.javaScript.identifier])
        model.selectScope(.keep)
        #expect(model.visible.count == 2)
        model.set(model.visible, selected: true)
        #expect(model.selected == inventory.all)
        model.selectScope(.app(xcode.id))
        model.set(model.visible, selected: false)
        #expect(!model.selected.contains(UTType.swiftSource.identifier))
        #expect(model.selected.contains(UTType.html.identifier))
        model.selectScope(.unavailable)
        model.set(model.visible, selected: true)
        #expect(model.selected.count == 3)
        model.selectScope(.all)
        model.reset(model.visible)
        #expect(model.selected == inventory.recommended)
    }

    @Test func filterDoesNotSilentlyLimitTheReview() throws {
        let model = EditorModel()
        model.inventory = inventory
        model.selected = inventory.all
        model.target = editor
        model.query = "Swift"
        #expect(model.visible.map(\.title) == ["swift"])
        let review = try #require(model.plan)
        #expect(review.changes.count == 3)
        #expect(review.alreadySet == 1)
        #expect(review.overrides == 2)
        model.set(model.visible, selected: false)
        #expect(review.changes.count == 3)
        #expect(model.plan?.changes.count == 2)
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

    @Test func canLimitChangesToOneApp() {
        let model = EditorModel()
        model.inventory = inventory
        model.selected = inventory.all
        model.selectScope(.app(chrome.id))
        model.clearOutsideView()
        #expect(model.selected == [UTType.html.identifier])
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
