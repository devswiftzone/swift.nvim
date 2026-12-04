# Commands

Every command below exists after `require("swift").setup()`. Commands of a
disabled feature are not created. Arguments in braces are described next to
each command.

## Project

:SwiftProjectInfo

: Print the detected project: type, root, and manifest, project or workspace
  path.

:SwiftDetectProject

: Clear the detection cache, detect again and print the result.

## Build and run

These work in Swift packages (`Package.swift`). See
[Build and run](features/build-and-run.md).

:SwiftBuild {configuration}

: Run `swift build`. `{configuration}` is optional: `debug` (default) or
  `release` add `-c debug` or `-c release`; any other text is passed to
  `swift build` as is. Adds `--target <name>` when a target is selected.
  Completes `debug` and `release`.

:SwiftRun {args}

: Run `swift run`, adding the current target's name when it is an executable.
  Optional `{args}` are appended after it.

:SwiftTest {args}

: Run `swift test`. Optional `{args}` are appended, for example
  `--filter MyTests`.

:SwiftClean

: Run `swift package clean`.

:SwiftBuildClose

: Close the build output window.

## Targets

:SwiftTargets

: List the project's targets with their type and mark the current one.
  Refreshes the target cache.

:SwiftSelectTarget

: Pick the current target with `vim.ui.select`.

:SwiftCurrentTarget

: Print the selected target, or the default one.

:SwiftTelescopeTargets

: Pick the current target with Telescope. Needs telescope.nvim.

## LSP

:SwiftToggleInlayHints

: Toggle inlay hints for the current buffer. Needs Neovim 0.10+.

## Formatting and linting

:SwiftFormat

: Format the current buffer with swift-format or swiftformat. See
  [Formatting](features/formatting.md).

:SwiftFormatSelection

: Format the visual selection with swift-format. With swiftformat it formats
  the whole buffer.

:SwiftLint

: Save the buffer, lint it with SwiftLint and report the number of errors and
  warnings. See [Linting](features/linting.md).

:SwiftLintFix

: Save the buffer, run `swiftlint lint --fix`, reload it and lint again.

## Debugging

See [Debugging](features/debugging.md).

:SwiftDebug

: Start LLDB on the current target's debug build. Asks for a path when the
  executable is not found.

:SwiftBuildAndDebug

: Run `swift build -c debug`, then start LLDB.

:SwiftBuildAndDebugTests

: Run `swift build --build-tests -c debug`, then start LLDB.

:SwiftDebugStop

: Stop the LLDB session.

:SwiftDebugContinue

: Send `continue`.

:SwiftDebugStepOver

: Send `next`.

:SwiftDebugStepInto

: Send `step`.

:SwiftDebugStepOut

: Send `finish`.

:SwiftBreakpointToggle

: Toggle a breakpoint on the cursor line.

:SwiftBreakpointClear

: Remove every breakpoint.

:SwiftDebugVariables

: Send `frame variable`.

:SwiftDebugBacktrace

: Send `bt`.

:SwiftDebugCommand {command}

: Send `{command}` (required) to LLDB, for example `run` or `p myVariable`.

:SwiftDebugUI

: Toggle the debug output window.

## Xcode

macOS only. See [Xcode](features/xcode.md).

:SwiftXcodeBuild {scheme}

: Run `xcodebuild -scheme {scheme} clean build`. `{scheme}` is optional:
  without it the command uses `default_scheme`, the only scheme, or asks.
  Completes scheme names.

:SwiftXcodeSchemes

: List the project's schemes.

:SwiftXcodeOpen

: Open the project or workspace in Xcode.

:SwiftTelescopeSchemes

: Pick a scheme with Telescope and build it. Needs telescope.nvim.

## Snippets

:SwiftSnippets

: List the bundled snippets by category. See [Snippets](features/snippets.md).

## Environment

:SwiftValidateEnvironment

: Check the Swift version against `.swift-version`, swiftly and the
  formatters, and show the results.

:SwiftVersionInfo

: Print the installed Swift version and the `.swift-version` requirement.

:SwiftInfo

: Print the active configuration.

## Experimental

:SwiftPreviewPanel

: Toggle a panel that lists `#Preview` blocks in the current file. The
  previews it opens are placeholders; see
  [Configuration](configuration.md#preview_panel-experimental).

<!-- panvimdoc-ignore-start -->

Next: [Keymaps](keymaps.md)

<!-- panvimdoc-ignore-end -->
