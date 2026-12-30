# Default Editor

I got tired of double-clicking a Markdown file and watching the wrong app open. I’d picked Zed and checked **Always Open With**, but the next `.md` file would open in some other app. It felt like macOS was ignoring me.

Then I’d run across a file type I’d never opened before and have to do it all over again. Most of the time I just wanted Zed.

I built **Default Editor** so I could see which Mac apps would open my code and text files before I double-clicked them. You can pick your favorite editor for several file types at once and leave the rest alone.

[Read the story on todd.sh](https://todd.sh/defaultapp) · [Build and open](#build-and-open)

![Default Editor showing text files in TextEdit, web files in Chrome and Swift in Xcode](Resources/Overview.png)

*An example with a small set of file types. Your Mac’s installed applications and file registrations determine the actual list.*

## Build and open

Default Editor targets macOS 14 or later. To build from source, use a Mac with Xcode and a Swift 6 toolchain. No third-party packages are required.

```sh
git clone https://github.com/toddsherman/default-editor.git
cd default-editor
./Scripts/build.sh
open "build/Default Editor.app"
```

The script builds and signs a local app for your Mac. You can drag **Default Editor.app** into Applications. The local build uses an ad hoc signature and has no Apple notarization.

## Review your defaults

1. **Look at the sidebar.** Each app shows how many file types it opens. Click an app to see the group, or search by extension, filename, language, or app name. Use ⌘R to refresh.
2. **Choose what should change.** When you launch the app, likely intentional defaults start unchecked. Open **Suggested to Keep** to see why and override any suggestion. **Select All** includes every supported type. **Recommended** restores the suggested selection.
3. **Check the total.** Switching sidebar tabs clears the checkboxes and keeps your chosen editor. Click **Recommended** to restore suggestions. Within a tab, the footer and review only include checked types matching the current search and category. Clearing a filter brings previously checked rows back into the selection.
4. **Pick an editor** from **Open with** or choose **Other Application…**. Click **OK** to see the proposed changes, grouped by current app. Click **Cancel** to go back without changing anything.
5. **Click Change Defaults** to apply the reviewed list to your macOS account. macOS may ask for additional confirmation. The app checks each result and lists any it cannot verify. **Stop** leaves completed changes in place.

## What counts as a file type?

The [catalog](Sources/EditorCore/Catalog.swift) covers more than 400 extensions and filenames across source code, scripts, data, configuration, build tools, web formats, and prose. The sidebar counts distinct macOS content types. Several names may share one default. For example, `Makefile` and `.mk` can appear on the same row.

**Unavailable** explains which names macOS cannot safely separate. For example, a Mac might classify `.ts` as video or a bare `.env` as generic data. A pattern such as `*.env` refers to filenames with an extension, like `development.env`. A particular file may also have its own override.

Default Editor reads system registrations and creates temporary sample names to check special files. It does not crawl your documents, modify file contents, or send scan results anywhere. It cannot guarantee an editor understands every format it opens.

## Development

Run `swift test` for catalog, recommendation, selection, review, and change-handling tests. Tests query macOS for metadata and simulate all changes. See the [project guide](index.md) and [verification notes](knowledge/testing.md) for implementation details and limitations.

To propose a format, include a sample filename, its intended use, and any other applications that commonly open it.

[MIT license](LICENSE)
