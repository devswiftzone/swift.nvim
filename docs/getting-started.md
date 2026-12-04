# Getting started

Open a Swift file inside a project, pick a target, build, and read the
diagnostics. This page walks through a first session; the full lists live in
[Commands](commands.md) and [Configuration](configuration.md).

## Open a project

```bash
cd MyPackage
nvim Sources/MyPackage/main.swift
```

When you enter a Swift buffer, swift.nvim looks upwards from the file's
directory for a project:

| Marker | Project type |
|--------|--------------|
| `Package.swift` | `spm` (Swift Package Manager) |
| `*.xcodeproj` | `xcode_project` |
| `*.xcworkspace` | `xcode_workspace` |

The nearest marker wins. When several sit in the same directory, a workspace
beats a project, and a project beats a package. A notification names the
detected project (turn it off with `features.project_detector.show_notification
= false`). Detection runs again when you change directory with `:cd`.

```vim
:SwiftProjectInfo    " show the detected project
:SwiftDetectProject  " clear the cache and detect again
```

The type and root are also stored in `b:swift_project_type` and
`b:swift_project_root`.

## Select a target

```vim
:SwiftTargets        " list targets; the current one is marked
:SwiftSelectTarget   " pick one with vim.ui.select
:SwiftCurrentTarget  " print the current target
```

Without a selection the current target is the first executable target, or the
first target. See [Build and run](features/build-and-run.md) for how the
selection changes `:SwiftBuild` and `:SwiftRun`.

## Build, run and test

```vim
:SwiftBuild          " swift build -c debug
:SwiftRun            " swift run
:SwiftTest           " swift test
```

Output streams into a split at the bottom; press `q` in it, or run
`:SwiftBuildClose`, to close it. A notification reports success or the exit
code. These commands work in Swift packages; for Xcode projects use
[`:SwiftXcodeBuild`](features/xcode.md).

## Read the diagnostics

- sourcekit-lsp reports errors and warnings as you type. Jump between them
  with `[d` and `]d` (see [Keymaps](keymaps.md)).
- SwiftLint diagnostics appear on open, after edits and after saving (see
  [Linting](features/linting.md)).
- The last build's error and warning counts are available to your statusline
  (see [Statusline](features/statusline.md)).

## Workflows

### Everyday development

1. Open a file; the LSP attaches and the project is detected.
2. Edit with completion, `gd`, `K` and `<leader>ca`.
3. Format with `:SwiftFormat` (or enable `format_on_save`).
4. `:SwiftBuild`, then `:SwiftTest`.

### Debugging an executable

1. `:SwiftSelectTarget` and pick the executable.
2. Put the cursor on a line and run `:SwiftBreakpointToggle`.
3. `:SwiftBuildAndDebug` builds in debug mode and starts LLDB.
4. `:SwiftDebugCommand run` launches the program; then step with
   `:SwiftDebugStepOver`, `:SwiftDebugStepInto` and `:SwiftDebugContinue`.

Details in [Debugging](features/debugging.md).

### Release build

```vim
:SwiftBuild release   " swift build -c release
```

The release binary is in `.build/release/`.

<!-- panvimdoc-ignore-start -->

Next: [Configuration](configuration.md)

<!-- panvimdoc-ignore-end -->
