---
type: decisions
title: Implementation decisions
description: The design choices behind the Mac utility and the alternatives considered.
---

## D1

Chosen by Codex for [R1](requirements.md#r1) and [R4](requirements.md#r4). Use Swift, SwiftUI and the public NSWorkspace content-type APIs. They support system consent and let Finder resolve defaults for existing and future files. Editing preference files directly is fragile and assigning handlers to individual files would require crawling users’ files.

## D2

Chosen by Codex for [R2](requirements.md#r2). Resolve a curated catalog on the current Mac. Group aliases by effective identifier so the user cannot select two conflicting defaults for the same type. Show unsupported names with reasons. Avoid setting a default for generic data or an unrelated registered format. See [observations and limits](knowledge/file-types.md).

## D3

Chosen by Codex for [R3](requirements.md#r3). Combine known editor bundle IDs with registered applications that declare an editing role for text or multiple languages. Provide a manual application picker. Listing every app that can display text would include browsers and unrelated viewers. See [discovery findings](knowledge/file-types.md#application-discovery).

## D4

Chosen by Codex for [R6](requirements.md#r6) and [R7](requirements.md#r7). Count distinct selectable content types by current app, with a separate group for unassigned types. A count of filename spellings would double-count shared settings. Base keep suggestions on the current handler and format, with extra care for Xcode packages. Use explainable local rules instead of assuming the same extension always belongs to a particular app.

## D5

Chosen by Codex for [R4](requirements.md#r4) and [R8](requirements.md#r8). Preserve the target editor when navigating. Within a tab, keep checkbox state while searching or changing categories. Derive the count and review from the intersection of checked and matching rows so hidden types cannot trigger changes. A global review could include hundreds of unintended requests. Only launch and an explicit Recommended action populate the suggested selection. A refresh must not silently add checks.

Freeze the review, omit existing matches, make changes sequentially and check each result. Parallel requests could overlap system prompts.

## D6

Chosen by Codex for [R1](requirements.md#r1) and [R5](requirements.md#r5). Target macOS 14 for SwiftUI Observation, use a dependency-free Swift package and build the application bundle locally with an ad hoc signature. This keeps builds independent of a developer account. Supporting older versions would require different state management. No prebuilt notarized release is part of the source distribution.

## D7

Chosen by Codex for [R9](requirements.md#r9). Keep the [README](README.md) opening personal and link to the [full story](https://todd.sh/defaultapp) so readers can get to the build steps quickly. Avoid diagnosing a macOS bug from the anecdote. [File-specific overrides](knowledge/file-types.md#read-only-findings-on-macos-2721) can also affect which app opens a file.
