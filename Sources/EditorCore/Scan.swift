import AppKit
import UniformTypeIdentifiers

public struct AppGroup: Identifiable, Sendable {
    public let app: Application?
    public let rows: [FileType]
    public var id: String { app?.id ?? "none" }
    public var name: String { app?.name ?? "No default" }

    public static func group(_ rows: [FileType]) -> [Self] {
        Dictionary(grouping: rows, by: { $0.current?.id }).values.map {
            AppGroup(app: $0.first?.current, rows: $0)
        }.sorted { lhs, rhs in
            if (lhs.app == nil) != (rhs.app == nil) { return lhs.app != nil }
            if lhs.rows.count != rhs.rows.count { return lhs.rows.count > rhs.rows.count }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }
}

public struct Inventory: Sendable {
    public let available: [FileType]
    public let unavailable: [FileType]
    public let editors: [Application]
    public let groups: [AppGroup]
    public let recommended: Set<String>
    public var all: Set<String> { Set(available.map(\.id)) }

    public init(rows: [FileType], editors: [Application]) {
        available = rows.filter { $0.unavailable == nil }
        unavailable = rows.filter { $0.unavailable != nil }
        self.editors = editors
        groups = AppGroup.group(available)
        recommended = Set(available.filter { $0.recommendation == nil }.map(\.id))
    }

    public static func scan() throws -> Inventory {
        let probe = try FilenameProbe()
        defer { try? FileManager.default.removeItem(at: probe.directory) }
        var cache = [URL: Application]()
        let rows = TypeResolver.collect(Catalog.formats, resolve: probe.resolve) { type in
            guard let url = NSWorkspace.shared.urlForApplication(toOpen: type) else { return nil }
            if let app = cache[url] { return app }
            let app = Application(url: url, bundleID: Bundle(url: url)?.bundleIdentifier)
            cache[url] = app
            return app
        }
        return Inventory(rows: rows, editors: EditorDiscovery.find())
    }
}

enum EditorDiscovery {
    static let known = [
        "com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.visualstudio.code.oss",
        "com.vscodium", "com.todesktop.230313mzl4w4u92", "com.exafunction.windsurf",
        "dev.zed.Zed", "dev.zed.Zed-Preview", "com.sublimetext.4", "com.sublimetext.3",
        "com.barebones.bbedit", "com.coteditor.CotEditor", "com.panic.Nova", "com.macromates.TextMate",
        "org.vim.MacVim", "org.gnu.Emacs", "com.apple.TextEdit", "com.apple.dt.Xcode",
        "com.jetbrains.intellij", "com.jetbrains.intellij.ce", "com.jetbrains.PyCharm",
        "com.jetbrains.WebStorm", "com.jetbrains.AppCode", "com.jetbrains.goland", "io.neovide.neovide"
    ]

    static func find() -> [Application] {
        let workspace = NSWorkspace.shared
        let knownURLs = known.compactMap { workspace.urlForApplication(withBundleIdentifier: $0) }
        let suggested = [UTType.plainText, .sourceCode, .json, .swiftSource, .javaScript]
            .flatMap { workspace.urlsForApplications(toOpen: $0) }
        var seen = Set<String>()
        var result = [Application]()
        for url in knownURLs + suggested {
            guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier,
                  FileManager.default.fileExists(atPath: url.path), !seen.contains(id),
                  id != Bundle.main.bundleIdentifier else { continue }
            let roles = bundle.object(forInfoDictionaryKey: "CFBundleDocumentTypes") as? [[String: Any]] ?? []
            guard known.contains(id) || isEditor(roles) else { continue }
            seen.insert(id)
            result.append(Application(url: url, bundleID: id))
        }
        return result.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func isEditor(_ roles: [[String: Any]]) -> Bool {
        let types: Set = ["public.source-code", "public.text", "public.script"]
        let code: Set = ["py", "c", "go", "rs", "rb", "js", "cpp", "swift", "ts", "java", "h", "css", "php"]
        var supported = Set<String>()
        for entry in roles where entry["CFBundleTypeRole"] as? String == "Editor" {
            let claims = entry["LSItemContentTypes"] as? [String] ?? []
            if !types.isDisjoint(with: claims) || claims == ["public.plain-text"] { return true }
            supported.formUnion(entry["CFBundleTypeExtensions"] as? [String] ?? [])
            for identifier in claims {
                if let type = UTType(identifier) { supported.formUnion(type.tags[.filenameExtension] ?? []) }
            }
        }
        return supported.intersection(code).count >= 3
    }
}
