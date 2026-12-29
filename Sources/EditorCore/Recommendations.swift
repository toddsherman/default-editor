import Foundation

/// Recommend preserving specialized workflows, based on the actual current handler.
/// A recommendation controls only the initial checkbox. It never changes an app.
enum Recommendations {
    static func reasonToKeep(_ row: FileType) -> String? {
        guard row.unavailable == nil else { return nil }
        if row.patterns.contains(.suffix("xcodeproj")) || row.patterns.contains(.suffix("xcworkspace")) {
            return "This package contains an entire Xcode project or workspace."
        }
        guard let app = row.current else { return nil }
        let key = app.id.lowercased()
        let name = app.name.lowercased()
        let tags = Set(row.patterns.map { $0.label.lowercased() })
        func has(_ extensions: String...) -> Bool { !tags.isDisjoint(with: extensions) }
        func named(_ words: String...) -> Bool { words.contains { name.contains($0) } }

        if key == "com.apple.dt.xcode" || name.hasPrefix("xcode") {
            if row.categories.contains(.code) || row.categories.contains(.build)
                || row.categories.contains(.scripts) || row.titles.contains("Xcode Settings")
                || has(".strings", ".stringsdict", ".xcstrings", ".plist", ".playground") {
                return "Xcode provides project context and development tools for this format."
            }
        }
        if has(".html", ".htm", ".xhtml", ".shtml", ".svg", ".xml", ".xsl", ".rss"),
           ["com.google.chrome", "com.apple.safari", "org.mozilla.firefox", "com.microsoft.edgemac",
            "com.brave.browser", "company.thebrowser.browser"].contains(key) || named("chrome", "safari", "firefox", "edge", "brave", "opera", "vivaldi", "arc", "browser", "orion", "zen") {
            return "Your browser displays this format as a page or graphic."
        }
        if has(".csv", ".tsv", ".tab"), named("numbers", "excel", "libreoffice", "calc", "tables", "table tool") {
            return "Your spreadsheet app opens this data in columns."
        }
        if has(".svg"), named("preview", "inkscape", "illustrator", "affinity", "sketch", "pixelmator", "figma") {
            return "This app displays or edits vector graphics."
        }
        if has(".md", ".markdown", ".mdown", ".mkd", ".mdx", ".org"),
           named("obsidian", "typora", "ia writer", "ulysses", "marked", "bear", "macdown", "zettlr", "logseq") {
            return "This app has dedicated writing or preview tools."
        }
        if has(".log") && named("console") { return "Console includes log search and filtering." }
        if has(".rtf") && named("textedit", "pages", "word", "libreoffice") {
            return "This app preserves rich text formatting."
        }
        if has(".applescript") && named("script editor", "script debugger") {
            return "This app can compile and run AppleScript."
        }
        if has(".sh", ".command", ".bash", ".zsh", ".fish", ".ksh", ".csh", ".tcsh")
            && named("terminal", "iterm", "warp", "ghostty") {
            return "This app runs scripts when you open them."
        }
        if has(".tcl", ".tk") && named("wish", "tclsh") { return "This app runs Tcl scripts." }
        if has(".ipynb") && named("jupyter") { return "This app can run notebook cells." }
        if (has(".java", ".kt", ".kts", ".gradle", ".scala") && named("intellij", "android studio", "eclipse"))
            || (has(".py", ".pyw", ".pyi", ".ipynb") && named("pycharm", "spyder"))
            || (has(".r", ".rmd", ".qmd") && named("rstudio", "positron"))
            || (has(".go") && named("goland")) || (has(".rs") && named("rustrover"))
            || (has(".tex", ".bib") && named("texshop", "texstudio")) {
            return "Your current app has specialized tools for this language."
        }
        return nil
    }
}
