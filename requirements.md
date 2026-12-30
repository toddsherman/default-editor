---
type: requirements
title: Requirements
description: User requests for a Mac utility that changes code and text file defaults in bulk.
---

## R1

Build a Mac app called Default Editor that sets one default application for opening code and text files across the computer.

## R2

Show a comprehensive list of code and text file types, including JSON, JavaScript and Makefiles. Include mixed-use text formats such as HTML.

## R3

Scan the Mac for likely applications and let the user choose one.

## R4

After the user clicks OK and confirms, set the chosen application as the default for all selected types.

## R5

Open source the project under the MIT license in the new public GitHub repository `toddsherman/default-editor`.

## R6

Provide a clear overview of which applications currently open which file types. Show the set of types for each application and its count.

## R7

On launch, start with recommended changes checked. Leave likely intentional defaults unchecked, such as HTML in Chrome and Xcode-related files in Xcode. Let users override the recommendations individually and with Select All.

## R8

Reset the file selection whenever the user switches sidebar tabs. The footer should count the checked types in the current view so it agrees with the group count when only one group is shown. With four checked Web types under Xcode, show “4 items selected.”

## R9

Explain on GitHub why Todd built Default Editor. Markdown files kept opening in unwanted apps despite choosing “Always Open With,” and new file types came with more unwanted defaults. Most of the time he wanted Zed.
