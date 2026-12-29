import Foundation
import UniformTypeIdentifiers

public struct Application: Identifiable, Hashable, Sendable {
    public let url: URL
    public let name: String
    public let id: String

    public init(url: URL, bundleID: String? = nil) {
        self.url = url
        name = url.deletingPathExtension().lastPathComponent
        id = bundleID ?? url.standardizedFileURL.path
    }
}

public struct FileType: Identifiable, Sendable {
    public let id: String
    public let contentType: UTType?
    public var titles: [String]
    public var categories: Set<FileCategory>
    public var patterns: [Pattern]
    public let current: Application?
    public let unavailable: String?

    public var title: String { titles.joined(separator: " / ") }
    public var aliases: String { patterns.map(\.label).joined(separator: ", ") }
    public var recommendation: String? { Recommendations.reasonToKeep(self) }

    public func matches(_ query: String) -> Bool {
        let identifier = contentType?.isDynamic == false ? contentType?.identifier ?? "" : ""
        let text = (titles + patterns.map(\.label) + categories.map(\.rawValue)
                    + [current?.name ?? "No default", identifier]).joined(separator: " ")
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { term in
            text.localizedCaseInsensitiveContains(String(term))
        }
    }
}

/// Resolve exact filenames on this machine. A bare .env and a file ending in .env
/// can have completely different types. Never inspect the user's own files.
struct FilenameProbe {
    let directory: URL

    init() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
    }

    func resolve(_ pattern: Pattern) -> UTType? {
        switch pattern {
        case .suffix(let ext):
            if ["xcodeproj", "xcworkspace"].contains(ext) {
                return UTType.types(tag: ext, tagClass: .filenameExtension, conformingTo: .directory)
                    .first { !$0.isDynamic }
            }
            return UTType(filenameExtension: ext)
        case .filename(let name):
            let url = directory.appendingPathComponent(name)
            do {
                try Data("sample\n".utf8).write(to: url, options: .withoutOverwriting)
                return try url.resourceValues(forKeys: [.contentTypeKey]).contentType
            } catch {
                return nil
            }
        }
    }
}

enum TypeResolver {
    static func restriction(for pattern: Pattern, type: UTType?) -> String? {
        guard let type else { return "macOS could not identify this format." }
        if type == .data || type == .item || type == .content || type == .text || type == .sourceCode || type == .script {
            return "No specific file type. Changing this could affect unrelated files."
        }
        if ["com.apple.xcode.project", "com.apple.dt.document.workspace"].contains(type.identifier) {
            return nil
        }
        if type.conforms(to: .directory) || type.conforms(to: .package)
            || (type.conforms(to: .executable) && !type.conforms(to: .text)) {
            return "This is a package, folder or executable on this Mac."
        }
        if type.isDynamic {
            guard case .suffix(let ext) = pattern, type.tags[.filenameExtension] == [ext] else {
                return "macOS cannot target this name separately from other files."
            }
            return nil
        }
        if type.conforms(to: .text) || ["public.svg-image", "com.apple.xcode.strings-dictionary"].contains(type.identifier) { return nil }
        let name = type.localizedDescription ?? type.identifier
        return "macOS identifies this as \(name). It may contain non-text data."
    }

    static func collect(_ formats: [Format], resolve: (Pattern) -> UTType?,
                        handler: (UTType) -> Application?) -> [FileType] {
        var result = [FileType]()
        var positions = [String: Int]()
        for format in formats {
            for pattern in format.patterns {
                let type = resolve(pattern)
                let reason = restriction(for: pattern, type: type)
                let id = reason == nil ? (type?.identifier ?? pattern.label) : "unavailable:" + pattern.label
                if let index = positions[id] {
                    result[index].patterns.append(pattern)
                    result[index].categories.insert(format.category)
                    if case .suffix = pattern, !result[index].titles.contains(format.title) {
                        result[index].titles.append(format.title)
                    }
                } else {
                    positions[id] = result.count
                    result.append(FileType(id: id, contentType: type, titles: [format.title],
                                           categories: [format.category], patterns: [pattern],
                                           current: type.flatMap(handler), unavailable: reason))
                }
            }
        }

        // Surface additional known tags of the same type without claiming conflicting aliases.
        let known = Set(formats.flatMap(\.patterns))
        for index in result.indices where result[index].unavailable == nil {
            guard let type = result[index].contentType else { continue }
            for ext in type.tags[.filenameExtension, default: []] where !ext.isEmpty {
                let pattern = Pattern.suffix(ext.lowercased())
                if !known.contains(pattern), !result[index].patterns.contains(pattern),
                   UTType(filenameExtension: ext) == type {
                    result[index].patterns.append(pattern)
                }
            }
        }
        // Surface familiar examples first, then keep less common variants easy to find.
        let common = ["txt", "json", "js", "mk", "md", "py", "html", "css", "yaml", "swift", "ts", "tsx",
                      "csv", "xml", "c", "cpp", "sh", "go", "rs", "java", "toml", "sql"]
        let ranks = Dictionary(uniqueKeysWithValues: common.enumerated().map { (Pattern.suffix($1), $0) })
        let ranked = result.map { row in
            (row, row.patterns.compactMap { ranks[$0] }.min() ?? Int.max)
        }
        return ranked.sorted { left, right in
            if left.1 != right.1 { return left.1 < right.1 }
            if left.0.title != right.0.title {
                return left.0.title.localizedStandardCompare(right.0.title) == .orderedAscending
            }
            return left.0.aliases.localizedStandardCompare(right.0.aliases) == .orderedAscending
        }.map { $0.0 }
    }
}
