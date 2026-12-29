---
type: research
title: Finder file types and application defaults
description: Local probes show which filenames share a type and when a broad association would be unsafe.
---

# How macOS matches filenames to defaults

[Apple’s UTType documentation](https://developer.apple.com/documentation/uniformtypeidentifiers/uttype-swift.struct) describes typed data and filename tags. [Extension lookup](https://developer.apple.com/documentation/uniformtypeidentifiers/uttype-swift.struct/init%28filenameextension%3Aconformingto%3A%29) can produce a dynamic identifier. [The NSWorkspace setter](https://developer.apple.com/documentation/appkit/nsworkspace/setdefaultapplication%28at%3Atoopen%3Acompletion%3A%29) targets a content type and can trigger additional system prompts. [The corresponding lookup](https://developer.apple.com/documentation/appkit/nsworkspace/urlforapplication%28toopen%3A%29-95cvp) identifies the current default. [Candidate apps](https://developer.apple.com/documentation/appkit/nsworkspace/urlsforapplications%28toopen%3A%29-60rkm) include some apps that are poor choices for editing.

## Read-only findings on macOS 27.2.1

With Swift 6.4, queried UTType by extension and read URLResourceValues.contentType on temporary files containing a short line of plain text. No handler was set during this experiment.

| Input | Observed type or behavior |
| --- | --- |
| Makefile, GNUmakefile, .mk, .mak | public.make-source |
| README, LICENSE, CMakeLists.txt, .txt | public.plain-text |
| .js, .mjs | com.netscape.javascript-source |
| .ts, .mts | MPEG transport streams, even though TypeScript was registered too for .ts |
| .tsx | com.microsoft.typescript |
| Dockerfile, .gitignore, .env | public.data |
| example.gitignore, example.env, example.go | Extension-specific dynamic types |
| .plist | com.apple.property-list, which also covers binary data |

Installed apps affect registrations. The observations explain [D2](../decisions.md#d2) and do not establish behavior on every Mac. A filename like `.env` has no extension. Treating it as `example.env` would falsely claim coverage. A file-specific override or content-based classification can also change what Finder opens.

## Application discovery

The test Mac returned browsers, a notes app and a spreadsheet alongside editors when asked for applications that open plain text. A spreadsheet’s document declarations even included plain text alongside comma-separated and tab-separated values. The [discovery filter](../Sources/EditorCore/Scan.swift) treats that combined declaration differently from an editor declaring plain text on its own. Third-party declarations vary, so the manual picker remains useful.

## Special registrations

On this Mac, JavaScript conformed to both text and executable types. A blanket exclusion of executable types would have removed JavaScript. Xcode projects and workspaces required looking for a directory type. A data-only extension lookup returned dynamic identifiers instead. The [resolver](../Sources/EditorCore/FileTypes.swift) permits those two known project identifiers while keeping broad folder types unavailable. The [recommendations](../Sources/EditorCore/Recommendations.swift) leave these packages unchecked even when another tool currently handles them.

The catalog is curated. Installed applications can add declarations or alter preferred identifiers. An extension-specific dynamic type may still be refused by macOS when applying a change. Recheck the type and default after installing or removing an editor.
