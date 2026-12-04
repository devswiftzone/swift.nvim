# Debugging

swift.nvim drives LLDB directly in a terminal job: no nvim-dap is needed.
Breakpoints are signs in the buffer, commands are sent to LLDB, and LLDB's
output is shown in a debug window. Building before debugging works for Swift
packages.

## Quick path

1. `:SwiftSelectTarget` and pick the executable (or test) target.
2. On the line to stop at, `:SwiftBreakpointToggle`. A `●` sign appears.
3. `:SwiftBuildAndDebug` builds with `swift build -c debug` and starts LLDB
   with the breakpoints already set.
4. `:SwiftDebugCommand run` launches the program.
5. When it stops, a `➤` sign marks the line; step with `:SwiftDebugStepOver`,
   `:SwiftDebugStepInto`, `:SwiftDebugStepOut`, or `:SwiftDebugContinue`.
6. Inspect with `:SwiftDebugVariables`, `:SwiftDebugBacktrace` or any LLDB
   command, for example `:SwiftDebugCommand p user.name`.
7. `:SwiftDebugStop` ends the session.

Every command is listed in [Commands](../commands.md#debugging); suggested F-key
mappings are in [Keymaps](../keymaps.md#recipe-keymaps).

## Which executable is debugged

`:SwiftDebug` uses the current target (see
[Build and run](build-and-run.md#selection-and-the-current-target)):

| Current target | Executable |
|----------------|------------|
| Name ends in `Test` or `Tests` | `.build/debug/<Package>PackageTests.xctest` |
| Any other target | `.build/debug/<target>` |

When that file does not exist, or the project is not a Swift package, you are
asked for a path. Build first, or use `:SwiftBuildAndDebug` /
`:SwiftBuildAndDebugTests` (`swift build --build-tests -c debug`), which start
LLDB after a successful build.

## LLDB

LLDB is found through `debugger.lldb_path`, then `$PATH`, then Xcode's
`lldb` on macOS. LLDB starts in the package root.

Breakpoints set before the session are sent to LLDB when it starts; toggling
during a session updates LLDB too. `:SwiftBreakpointClear` removes them all.

## Debug window

`debugger.window.position` places the output window at the `"bottom"`, on the
`"right"` or in a centered `"float"`; `window.size` is its height or width.
`:SwiftDebugUI` toggles it and `q` closes it. Signs and their highlight groups
are set with `debugger.signs` and `debugger.colors`; see
[Configuration](../configuration.md#debugger).

## nvim-dap

If nvim-dap is installed, `setup()` also registers, when they are not already
defined:

- an `lldb` adapter running `lldb-vscode` or `lldb-dap` from `$PATH`
  (falling back to `/usr/bin/lldb-dap`);
- a `Debug Swift Executable` configuration for Swift that launches
  `.build/debug/<current target>` in SPM projects, or asks for a path.

Your own `dap.adapters.lldb` and `dap.configurations.swift` take precedence.
