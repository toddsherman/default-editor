import AppKit
import UniformTypeIdentifiers

/// An immutable review. Filtering the UI never silently changes the set being confirmed.
public struct ChangePlan: Identifiable, Sendable {
    public let id = UUID()
    public let target: Application
    public let changes: [FileType]
    public let alreadySet: Int
    public let overrides: Int

    public init(inventory: Inventory, selected: Set<String>, target: Application) {
        self.target = target
        let included = inventory.available.filter { selected.contains($0.id) }
        changes = included.filter { $0.current?.id != target.id }
        alreadySet = included.count - changes.count
        overrides = changes.filter { $0.recommendation != nil }.count
    }
}

public struct ChangeResult: Sendable {
    public let plan: ChangePlan
    public var verified = 0
    public var errors = [String: String]()
    public var remaining: Int { plan.changes.count - verified - errors.count }
}

@MainActor
public protocol DefaultHandler {
    func assign(_ target: Application, to type: UTType) async throws
    func current(_ type: UTType) -> Application?
}

public struct MacHandler: DefaultHandler {
    public init() {}

    public func assign(_ target: Application, to type: UTType) async throws {
        try await NSWorkspace.shared.setDefaultApplication(at: target.url, toOpen: type)
    }

    public func current(_ type: UTType) -> Application? {
        guard let url = NSWorkspace.shared.urlForApplication(toOpen: type) else { return nil }
        return Application(url: url, bundleID: Bundle(url: url)?.bundleIdentifier)
    }
}

extension ChangePlan {
    /// Serialize changes because macOS may present a consent dialog for each request.
    @MainActor
    public func apply(using handler: DefaultHandler,
                      progress: (Int, FileType) -> Void) async -> ChangeResult {
        var result = ChangeResult(plan: self)
        for (index, row) in changes.enumerated() {
            if Task.isCancelled { break }
            guard let type = row.contentType, row.unavailable == nil else { continue }
            progress(index, row)
            let current = handler.current(type)
            if current?.id != target.id {
                guard current?.id == row.current?.id else {
                    result.errors[row.id] = "The default changed since review. Refresh and check again."
                    continue
                }
                do {
                    try await handler.assign(target, to: type)
                } catch {
                    result.errors[row.id] = error.localizedDescription
                    continue
                }
            }
            if handler.current(type)?.id == target.id {
                result.verified += 1
            } else {
                result.errors[row.id] = "macOS did not confirm the new default."
            }
            await Task.yield()
        }
        return result
    }
}
