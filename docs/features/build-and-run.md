# Build and run

The build runner wraps `swift build`, `swift run`, `swift test` and
`swift package clean` for Swift packages; the target manager decides which
target they act on. For Xcode projects see [Xcode](xcode.md).

## Commands

| Command | Runs |
|---------|------|
| `:SwiftBuild` | `swift build -c debug [--target <selected>]` |
| `:SwiftBuild release` | `swift build -c release [--target <selected>]` |
| `:SwiftRun {args}` | `swift run [<executable>] {args}` |
| `:SwiftTest {args}` | `swift test {args}` |
| `:SwiftClean` | `swift package clean` |

Arguments are documented in [Commands](../commands.md#build-and-run).

Every command:

1. saves all buffers (`auto_save`);
2. runs in the package root (the directory of `Package.swift`);
3. streams stdout and stderr into the `Swift Build Output` split;
4. ends with the exit code and elapsed time, and a notification.

Press `q` in the output window or run `:SwiftBuildClose` to close it. Outside
a Swift package the commands warn `Not in a Swift Package project`.

## Targets

Targets come from `swift package dump-package`, which runs in the background.
Until it answers, and when it fails, they are read from `Package.swift`
directly. The list is cached for 60 seconds; `:SwiftTargets` refreshes it.

| Target type | Source |
|-------------|--------|
| `executable` | `executableTarget` / `"executable"` |
| `test` | `testTarget` / `"test"` |
| `library` | any other target |

Target management is for Swift packages. In Xcode projects, work with schemes
instead (see [Xcode](xcode.md)).

### Selection and the current target

`:SwiftSelectTarget` (or `:SwiftTelescopeTargets`) stores your choice in
`vim.g.swift_current_target` and `vim.b.swift_current_target`. A selection
that is not a target of the current project is ignored.

| Situation | `:SwiftBuild` | `:SwiftRun` |
|-----------|---------------|-------------|
| A target is selected | builds `--target <selected>` | runs it if it is an executable |
| Nothing selected | builds the whole package | runs the first executable target |

Without a selection the current target is the first executable target, or the
first target when there is none.

### Using the target from Lua

```lua
local tm = require("swift.features.target_manager")
tm.get_current_target()   -- name or nil
tm.get_selected_target()  -- explicit selection only, or nil
tm.get_targets()          -- { { name = "App", type = "executable" }, ... }
```

## Build state

The last command's status, kind, exit code, duration and error and warning
counts are exposed through [`require("swift").status()`](statusline.md).
Errors are counted once per unique line in the output.

Options: [Configuration](../configuration.md#build_runner).
