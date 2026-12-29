import Foundation

public enum FileCategory: String, CaseIterable, Sendable {
    case text = "Text & Notes"
    case code = "Source Code"
    case web = "Web"
    case scripts = "Scripts"
    case data = "Data"
    case config = "Configuration"
    case build = "Build & Tools"
    case docs = "Markup & Docs"

    public var symbol: String {
        switch self {
        case .text: "doc.plaintext"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .web: "globe"
        case .scripts: "terminal"
        case .data: "curlybraces"
        case .config: "slider.horizontal.3"
        case .build: "hammer"
        case .docs: "text.book.closed"
        }
    }
}

public enum Pattern: Hashable, Sendable {
    case suffix(String)
    case filename(String)

    private static let dotfiles = Set(Catalog.formats.flatMap(\.patterns).compactMap { pattern -> String? in
        if case .filename(let name) = pattern { return name }
        return nil
    })

    public var label: String {
        switch self {
        case .suffix(let ext): Self.dotfiles.contains("." + ext) ? "*." + ext : "." + ext
        case .filename(let name): name
        }
    }
}

public struct Format: Sendable {
    public let category: FileCategory
    public let title: String
    public let patterns: [Pattern]

    init(_ category: FileCategory, _ title: String, _ extensions: String = "", names: String = "") {
        self.category = category
        self.title = title
        self.patterns = extensions.split(separator: " ").map { .suffix(String($0)) }
            + names.split(separator: " ").map { .filename(String($0)) }
    }
}

/// Common formats first. These are inputs to system type resolution, not hard-coded UTIs.
public enum Catalog {
    public static let formats: [Format] = [
        .init(.text, "Plain Text", "txt text", names: "README LICENSE COPYING AUTHORS"),
        .init(.docs, "Markdown", "md markdown mdown mkd mkdn mdtxt mdwn"),
        .init(.data, "JSON", "json"),
        .init(.web, "JavaScript", "js mjs cjs"),
        .init(.web, "TypeScript", "ts tsx mts cts"),
        .init(.scripts, "Python", "py pyw pyi pyx pxd pxi"),
        .init(.web, "HTML", "html htm shtml xhtml"),
        .init(.web, "CSS", "css"),
        .init(.build, "Makefile", "mk mak make gmk", names: "Makefile GNUmakefile"),
        .init(.config, "YAML", "yaml yml"),
        .init(.code, "Swift", "swift"),
        .init(.scripts, "Shell Script", "sh bash zsh ksh fish csh tcsh command"),
        .init(.data, "CSV", "csv"),
        .init(.data, "XML", "xml"),
        .init(.config, "TOML", "toml"),
        .init(.code, "C", "c"),
        .init(.code, "C Header", "h"),
        .init(.code, "C++", "cpp cc cxx c++ cp cppm ixx"),
        .init(.code, "C++ Header", "hpp hh hxx h++ inl tpp ipp"),
        .init(.code, "Go", "go"),
        .init(.code, "Rust", "rs"),
        .init(.code, "Java", "java"),
        .init(.code, "C#", "cs csx"),
        .init(.data, "SQL", "sql"),
        .init(.config, "Configuration", "conf cfg config cnf"),
        .init(.config, "INI", "ini"),
        .init(.text, "Log", "log"),
        .init(.web, "SVG", "svg"),

        .init(.text, "Notes", "textile todo notes"),
        .init(.text, "Readme & License", "readme license", names: "CHANGELOG NOTICE TODO NEWS INSTALL"),
        .init(.text, "Subtitles", "srt vtt ssa ass"),
        .init(.text, "Rich Text", "rtf"),
        .init(.text, "Org Mode", "org"),
        .init(.text, "Fountain", "fountain"),
        .init(.text, "Gettext", "po pot"),
        .init(.text, "Strings", "strings stringsdict xcstrings"),

        .init(.code, "Ada", "adb ads ada"),
        .init(.code, "Assembly", "asm s inc"),
        .init(.code, "Clojure", "clj cljs cljc edn"),
        .init(.code, "COBOL", "cob cbl cpy"),
        .init(.code, "CoffeeScript", "coffee litcoffee"),
        .init(.code, "Crystal", "cr"),
        .init(.code, "CUDA", "cu cuh"),
        .init(.code, "D", "d di"),
        .init(.code, "Dart", "dart"),
        .init(.code, "Delphi / Pascal", "pas pp dpr lpr"),
        .init(.code, "Elixir", "ex exs"),
        .init(.code, "Elm", "elm"),
        .init(.code, "Erlang", "erl hrl"),
        .init(.code, "F#", "fs fsi fsx"),
        .init(.code, "Fortran", "f for f77 f90 f95 f03 f08"),
        .init(.code, "GDScript", "gd"),
        .init(.code, "GLSL", "glsl vert frag geom tesc tese comp"),
        .init(.code, "Groovy", "groovy gvy"),
        .init(.code, "Haskell", "hs lhs"),
        .init(.code, "HLSL", "hlsl hlsli fx"),
        .init(.code, "Julia", "jl"),
        .init(.code, "Kotlin", "kt kts"),
        .init(.code, "Lean", "lean"),
        .init(.code, "Lisp", "lisp lsp el"),
        .init(.code, "OpenCL / Lisp", "cl"),
        .init(.code, "Metal", "metal"),
        .init(.code, "Nim", "nim nims nimble"),
        .init(.code, "Objective-C", "m"),
        .init(.code, "Objective-C++", "mm"),
        .init(.code, "OCaml", "ml mli mll mly"),
        .init(.code, "Odin", "odin"),
        .init(.code, "Perl", "pl pm t pod"),
        .init(.code, "Prolog", "prolog pro"),
        .init(.code, "PureScript", "purs"),
        .init(.code, "R / Rez", "r"),
        .init(.code, "Racket", "rkt"),
        .init(.code, "Reason", "re rei"),
        .init(.code, "ReScript", "res resi"),
        .init(.code, "Scala", "scala sc"),
        .init(.code, "Scheme", "scm ss"),
        .init(.code, "Smalltalk", "st"),
        .init(.code, "Solidity", "sol"),
        .init(.code, "SystemVerilog", "sv svh"),
        .init(.code, "Vala", "vala vapi"),
        .init(.code, "Verilog", "v vh"),
        .init(.code, "VHDL", "vhd vhdl"),
        .init(.code, "Visual Basic", "vb vbs bas"),
        .init(.code, "WebAssembly Text", "wat wast"),
        .init(.code, "WebGPU Shader", "wgsl"),
        .init(.code, "Zig", "zig zon"),

        .init(.web, "React JSX", "jsx"),
        .init(.web, "Vue", "vue"),
        .init(.web, "Svelte", "svelte"),
        .init(.web, "Astro", "astro"),
        .init(.web, "Sass", "scss sass"),
        .init(.web, "Less", "less"),
        .init(.web, "Stylus", "styl"),
        .init(.web, "PostCSS", "pcss postcss"),
        .init(.web, "PHP", "php phtml php3 php4 php5 phps"),
        .init(.web, "ASP.NET", "asp aspx ascx asax cshtml razor"),
        .init(.web, "JavaServer Pages", "jsp jspx"),
        .init(.web, "Haml", "haml"),
        .init(.web, "Pug", "pug jade"),
        .init(.web, "Handlebars", "hbs handlebars mustache"),
        .init(.web, "ERB", "erb"),
        .init(.web, "Embedded JavaScript", "ejs"),
        .init(.web, "Liquid", "liquid"),
        .init(.web, "Jinja", "jinja jinja2 j2"),
        .init(.web, "Nunjucks", "njk nunjucks"),
        .init(.web, "Twig", "twig"),
        .init(.web, "Web Manifest", "webmanifest"),
        .init(.web, "HTTP Request", "http rest"),

        .init(.scripts, "AppleScript", "applescript"),
        .init(.scripts, "Ruby", "rb rbw rake gemspec ru", names: "Gemfile Rakefile Podfile Fastfile Brewfile"),
        .init(.scripts, "Lua", "lua luau"),
        .init(.scripts, "PowerShell", "ps1 psm1 psd1"),
        .init(.scripts, "Batch", "bat cmd"),
        .init(.scripts, "Tcl", "tcl tk"),
        .init(.scripts, "AWK", "awk"),
        .init(.scripts, "sed", "sed"),
        .init(.scripts, "Vim Script", "vim", names: ".vimrc"),
        .init(.scripts, "Nushell", "nu"),
        .init(.scripts, "Shell Profile", names: ".bashrc .bash_profile .zshrc .zprofile .profile .zshenv"),

        .init(.data, "JSON with Comments", "jsonc"),
        .init(.data, "JSON Lines", "jsonl ndjson"),
        .init(.data, "JSON5", "json5"),
        .init(.data, "JSON-LD", "jsonld"),
        .init(.data, "Jsonnet", "jsonnet libsonnet"),
        .init(.data, "TSV", "tsv tab"),
        .init(.data, "GraphQL", "graphql gql graphqls"),
        .init(.data, "Protocol Buffers", "proto"),
        .init(.data, "XML Schema", "xsd dtd xsl xslt xquery xq rng"),
        .init(.data, "RSS & Atom", "rss atom"),
        .init(.data, "Turtle", "ttl"),
        .init(.data, "Jupyter Notebook", "ipynb"),
        .init(.data, "Prisma", "prisma"),
        .init(.data, "Avro Schema", "avsc avdl"),
        .init(.data, "Thrift", "thrift"),

        .init(.config, "Properties", "properties"),
        .init(.config, "Property List", "plist"),
        .init(.config, "Environment", "env", names: ".env .env.local .env.example"),
        .init(.config, "EditorConfig", "editorconfig", names: ".editorconfig"),
        .init(.config, "Git", "gitignore gitattributes gitconfig gitmodules", names: ".gitignore .gitattributes .gitconfig .gitmodules"),
        .init(.config, "Ignore Rules", "ignore dockerignore npmignore", names: ".ignore .dockerignore .npmignore .prettierignore"),
        .init(.config, "Package Settings", names: ".npmrc .yarnrc .nvmrc .prettierrc .eslintrc .babelrc"),
        .init(.config, "Apache", "htaccess", names: ".htaccess"),
        .init(.config, "Nix", "nix"),
        .init(.config, "Terraform", "tf tfvars hcl"),
        .init(.config, "Systemd", "service timer socket target"),
        .init(.config, "Xcode Settings", "xcconfig xcscheme entitlements pbxproj xcfilelist storyboard xib swiftinterface"),
        .init(.config, "Xcode Project", "xcodeproj xcworkspace"),
        .init(.config, "Code Workspace", "code-workspace code-snippets"),
        .init(.config, "Sublime Text", "sublime-settings sublime-project sublime-syntax"),

        .init(.build, "CMake", "cmake", names: "CMakeLists.txt"),
        .init(.build, "Docker", "dockerfile", names: "Dockerfile Containerfile"),
        .init(.build, "Gradle", "gradle"),
        .init(.build, "Bazel", "bzl bazel", names: "BUILD WORKSPACE"),
        .init(.build, "Meson", names: "meson.build"),
        .init(.build, "Ninja", "ninja"),
        .init(.build, "Just", "just", names: "justfile"),
        .init(.build, "Jenkins", names: "Jenkinsfile"),
        .init(.build, "Procfile", names: "Procfile"),
        .init(.build, "Patch", "patch diff"),
        .init(.build, "Linter Settings", names: ".clang-format .clang-tidy .swiftlint.yml"),
        .init(.build, "Go Workspace", names: "go.mod go.sum go.work"),
        .init(.build, "Parser Grammar", "y yy yacc lex g4"),

        .init(.docs, "MDX", "mdx"),
        .init(.docs, "reStructuredText", "rst restx"),
        .init(.docs, "AsciiDoc", "adoc asciidoc asc"),
        .init(.docs, "TeX & LaTeX", "tex latex ltx sty cls dtx"),
        .init(.docs, "BibTeX", "bib bst"),
        .init(.docs, "Typst", "typ"),
        .init(.docs, "Quarto", "qmd"),
        .init(.docs, "R Markdown", "rmd rnw"),
        .init(.docs, "Mermaid", "mmd mermaid"),
        .init(.docs, "Graphviz", "gv dot"),
        .init(.docs, "PlantUML", "puml plantuml"),
        .init(.docs, "Wiki Markup", "wiki mediawiki"),
        .init(.docs, "man Page", "man roff")
    ]
}
