import Foundation
import UniformTypeIdentifiers
import Testing
@testable import EditorCore

let editor = Application(url: URL(fileURLWithPath: "/Example/Editor.app"), bundleID: "example.editor")
let chrome = Application(url: URL(fileURLWithPath: "/Example/Google Chrome.app"), bundleID: "com.google.Chrome")
let xcode = Application(url: URL(fileURLWithPath: "/Example/Xcode.app"), bundleID: "com.apple.dt.Xcode")

func makeRow(_ ext: String, _ type: UTType, _ app: Application? = nil, _ category: FileCategory = .code) -> FileType {
    TypeResolver.collect([Format(category, ext, ext)], resolve: { _ in type }, handler: { _ in app })[0]
}

@Test func catalogHasUniqueAndSafeInputs() {
    let patterns = Catalog.formats.flatMap(\.patterns)
    #expect(patterns.count > 400)
    #expect(Set(patterns).count == patterns.count)
    #expect(patterns.contains(.filename("Makefile")))
    #expect(patterns.contains(.suffix("js")))
    #expect(patterns.contains(.suffix("json")))
    #expect(patterns.allSatisfy { !$0.label.contains("/") && !$0.label.isEmpty })
    #expect(Pattern.suffix("env").label != Pattern.filename(".env").label)
}

@Test func aliasesUseOneDefault() {
    let rows = TypeResolver.collect([Format(.web, "JavaScript", "js mjs")],
                                    resolve: { _ in .javaScript }, handler: { _ in editor })
    #expect(rows.count == 1)
    #expect(rows[0].patterns.contains(.suffix("mjs")))
    #expect(rows[0].patterns.contains(.suffix("js")))
    #expect(rows[0].unavailable == nil)
    #expect(rows[0].matches("JAVA editor"))
    #expect(rows[0].matches(".MJS"))
    #expect(!rows[0].matches("python"))
}

@Test func unsafeTypesAreNotSelectable() {
    for type: UTType? in [nil, .item, .content, .text, .data, .sourceCode, .script, .movie, .image,
                         .applicationBundle, .directory, .executable, .propertyList] {
        #expect(TypeResolver.restriction(for: .suffix("ts"), type: type) != nil)
    }
    #expect(TypeResolver.restriction(for: .filename("Dockerfile"), type: .data) != nil)
    #expect(TypeResolver.restriction(for: .suffix("js"), type: .javaScript) == nil)
    #expect(TypeResolver.restriction(for: .filename("Makefile"), type: .plainText) == nil)
}

@Test func dynamicTypesRequireASpecificExtension() throws {
    let type = try #require(UTType(filenameExtension: "editorunregisteredxyz"))
    #expect(type.isDynamic)
    #expect(TypeResolver.restriction(for: .suffix("editorunregisteredxyz"), type: type) == nil)
    #expect(TypeResolver.restriction(for: .suffix("somethingelse"), type: type) != nil)
    #expect(TypeResolver.restriction(for: .filename("bare.editorunregisteredxyz"), type: type) != nil)
}

@Test func overviewCountsUniqueTypesAndUnassignedSeparately() {
    let rows = [makeRow("html", .html, chrome), makeRow("swift", .swiftSource, xcode),
                makeRow("m", .objectiveCSource, xcode), makeRow("json", .json), makeRow("ts", .movie)]
    let inventory = Inventory(rows: rows, editors: [])
    #expect(inventory.groups.map(\.name) == ["Xcode", "Google Chrome", "No default"])
    #expect(inventory.groups.map { $0.rows.count } == [2, 1, 1])
    #expect(inventory.available.count == 4)
    #expect(inventory.unavailable.count == 1)
    #expect(inventory.recommended == [UTType.json.identifier])
}

@Test func selectBasedOnCurrentHandler() {
    #expect(makeRow("html", .html, chrome, .web).recommendation != nil)
    #expect(makeRow("html", .html, editor, .web).recommendation == nil)
    #expect(makeRow("html", .html, nil, .web).recommendation == nil)
    #expect(makeRow("swift", .swiftSource, xcode).recommendation != nil)
    #expect(makeRow("swift", .swiftSource, editor).recommendation == nil)
    #expect(makeRow("js", .javaScript, editor, .web).recommendation == nil)
    let numbers = Application(url: URL(fileURLWithPath: "/Example/Numbers.app"))
    #expect(makeRow("csv", .commaSeparatedText, numbers, .data).recommendation != nil)
    #expect(makeRow("csv", .commaSeparatedText, editor, .data).recommendation == nil)
}

@Test func applicationDiscoveryFiltersViewersAndSpreadsheetClaims() {
    #expect(!EditorDiscovery.isEditor([["CFBundleTypeRole": "Viewer", "LSItemContentTypes": ["public.text"]]]))
    #expect(!EditorDiscovery.isEditor([["CFBundleTypeRole": "Editor",
                                        "LSItemContentTypes": ["public.comma-separated-values-text", "public.plain-text"]]]))
    #expect(EditorDiscovery.isEditor([["CFBundleTypeRole": "Editor", "LSItemContentTypes": ["public.source-code"]]]))
    #expect(EditorDiscovery.isEditor([["CFBundleTypeRole": "Editor", "CFBundleTypeExtensions": ["js", "c", "go"]]]))
}

@Test func realScanIsCompleteAndDisjoint() throws {
    let inventory = try Inventory.scan()
    let rows = inventory.available + inventory.unavailable
    let covered = rows.flatMap(\.patterns)
    #expect(Set(Catalog.formats.flatMap(\.patterns)).isSubset(of: Set(covered)))
    #expect(inventory.available.allSatisfy { $0.contentType != nil && $0.contentType != .data })
    #expect(inventory.available.contains { $0.patterns.contains(.suffix("json")) })
    #expect(inventory.available.contains { $0.patterns.contains(.suffix("js")) })
    #expect(Set(rows.map(\.id)).count == rows.count)
    #expect(inventory.groups.flatMap(\.rows).count == inventory.available.count)
    #expect(inventory.recommended.isSubset(of: inventory.all))
    #expect(Set(inventory.editors.map(\.id)).count == inventory.editors.count)
}
