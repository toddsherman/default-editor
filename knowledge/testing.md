---
type: verification
title: Build and verification
description: How to repeat the read-only tests and what remains unverified about Finder changes.
---

# Verification

## Automated checks

Run `swift test`, then `./Scripts/build.sh`. The [catalog tests](../Tests/DefaultEditorTests/CatalogTests.swift) include a real read-only scan. The [change tests](../Tests/DefaultEditorTests/ChangeTests.swift) supply a fake handler even when exercising the confirmation path. The fake supports rejected requests, an apparent success with no effect, intervening changes and cancellation.

On macOS 27.2.1 with Swift 6.4, 20 tests passed for 0.1.1. The native release bundle targets macOS 14. The tests exercise navigation from All File Types through application groups, Suggested to Keep, unassigned types, Unavailable and back. They check that refresh leaves a cleared selection empty, that search narrows the review, and that a simulated write touches only the checked types matching the category and tab.

## Interface checks

The regression for [R8](../requirements.md#r8) reproduced a stale selection across tabs before the fix. The group header counted matching rows, while the footer and proposed writes used all checked identifiers. Check both the displayed count and the [review input](../Sources/DefaultEditor/DefaultEditor.swift) when changing filters.

Rendered the SwiftUI view with sample Xcode associations for JavaScript, HTML, CSS and TypeScript. After selecting the Xcode group, filtering to Web and checking those four types, both counts were four. With Xcode as the destination the footer showed zero changes and four existing matches. With another target the automated test verified four simulated writes and excluded hidden types. The preview uses sample associations because the system defaults can change between runs.

The installed 0.1.1 bundle matched the release build and passed `codesign --verify --deep --strict`. The prior running session was left open, so the 0.1.1 visual check used a separate rendering of the app view. The README uses illustrative data.

## Limits and live test procedure

The test suite and visual checks did not change real defaults. System consent, persistence across login, handling of dynamic identifiers and Finder double-click behavior still require a live test. Earlier macOS versions and Intel Macs have not been exercised.

For a live test, use a disposable macOS account and two installed editors. Record the current defaults for a standard text format and one extension-specific dynamic type. Clear the selection, choose just those two rows, and cancel the review once. Confirm that both original handlers remain. Repeat and apply, record any prompts and compare the report with Finder’s Get Info and double-click behavior on benign sample files. Check a shared alias, an unchecked format and the same defaults after signing in again. Dispose of the test account or restore its original preferences.
