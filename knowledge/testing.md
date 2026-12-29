---
type: verification
title: Build and verification
description: How to repeat the read-only tests and what remains unverified about Finder changes.
---

# Verification

## Automated checks

Run `swift test`, then `./Scripts/build.sh`. The [catalog tests](../Tests/DefaultEditorTests/CatalogTests.swift) include a real read-only scan. The [change tests](../Tests/DefaultEditorTests/ChangeTests.swift) supply a fake handler even when exercising the confirmation path. The fake supports rejected requests, an apparent success with no effect, intervening changes and cancellation.

On macOS 27.2.1 with Xcode 27.0 and Swift 6.4, 18 tests passed. The scan found 330 selectable types, 54 unavailable names and 12 keep suggestions. These values depend on installed applications. The release bundle was built for the host Mac with a minimum deployment target of macOS 14.

## Interface checks

In the running debug build, toggled an individual row, opened the recommendations, overrode a suggestion, chose a discovered editor, opened the review and cancelled. Verified that the review excluded current matches and that the main view returned. Also rendered the interface in light and dark appearances with example defaults. The README uses a sample set, independent of the actual machine’s application groupings.

In the installed release, checked the Xcode filter, applied Select Shown and Clear others to the selection, and observed only that group remained selected. Select All included all 330 supported types. Recommended restored 318. Searching for `.ts` exposed both partial matches and the reason for the unavailable exact extension. Returned to the initial selection with no target chosen. The installed bundle passed `codesign --verify --deep --strict`.

## Limits and live test procedure

No real default was changed. System consent, persistence across login, handling of dynamic identifiers and Finder double-click behavior still require a live test. Earlier macOS versions and Intel Macs have not been exercised.

For a live test, use a disposable macOS account and two installed editors. Record the current defaults for a standard text format and one extension-specific dynamic type. Clear the selection, choose just those two rows, and cancel the review once. Confirm that both original handlers remain. Repeat and apply, record any prompts and compare the report with Finder’s Get Info and double-click behavior on benign sample files. Check a shared alias, an unchecked format and the same defaults after signing in again. Dispose of the test account or restore its original preferences.
