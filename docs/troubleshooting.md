# Troubleshooting

Start with `:checkhealth swift`: it reports what is missing and where each
tool was found (see [Installation](installation.md#verify-the-installation)).

## Where to look

| What | Where |
|------|-------|
| Notifications and errors | `:messages` |
| Active configuration | `:SwiftInfo` |
| Detected project | `:SwiftProjectInfo` |
| Swift version and `.swift-version` | `:SwiftVersionInfo`, `:SwiftValidateEnvironment` |
| LSP client state | `:checkhealth vim.lsp` (Neovim 0.11+) |
| Build output | The `Swift Build Output` split |

The plugin writes no log file; everything goes through `vim.notify`.

## Common problems

### sourcekit-lsp not found

The plugin warns `sourcekit-lsp not found. Please install Swift toolchain.`
and starts no LSP. Make sure `sourcekit-lsp` is on `$PATH` (it ships with the
toolchain), or set `features.lsp.sourcekit_path`.

### No LSP on Neovim 0.10

On Neovim 0.10 the client is set up through nvim-lspconfig. Install it, or
upgrade to Neovim 0.11+, where it is not needed.

### Not in a Swift Package project

`:SwiftBuild`, `:SwiftRun`, `:SwiftTest` and `:SwiftClean` only work when the
nearest project marker is `Package.swift`. Check `:SwiftProjectInfo`. A
`*.xcodeproj` or `*.xcworkspace` in the same or a closer directory takes
precedence; use the [Xcode commands](features/xcode.md) there.

### Link error on Linux: `ld -version_details`

With Swift 6.4 on Linux, `swift build` with the default build system can fail
at link time with:

```text
Could not parse output of `/usr/sbin/ld -version_details` as JSON
```

The native build system works. Pass it as the build argument:

```vim
:SwiftBuild --build-system native
:SwiftTest --build-system native
```

`:SwiftBuild` passes any argument other than `debug` or `release` to
`swift build` unchanged (the build is then debug, SwiftPM's default).
`:SwiftBuildAndDebug` always uses the default build system.

### Formatter not found

`:SwiftFormat` reports `No Swift formatter found. Install swift-format or
swiftformat.` Install one, or set `features.formatter.swift_format_path` or
`swiftformat_path`. See [Formatting](features/formatting.md).

### SwiftLint failed

`SwiftLint failed: <reason>` means SwiftLint crashed, timed out or rejected
the configuration; the previous diagnostics stay. Run `swiftlint lint` in a
terminal to see the full error, usually an invalid `.swiftlint.yml`.

### No SwiftLint diagnostics for a file

The file is probably listed under `excluded:` in `.swiftlint.yml`, or
`swiftlint` is not installed (automatic lints then do nothing; `:SwiftLint`
warns). See [Linting](features/linting.md#configuration-file-and-exclusions).

### Debugger asks for a path

The current target's debug build was not found in `.build/debug/`. Build it
first or use `:SwiftBuildAndDebug`, and check `:SwiftCurrentTarget`. See
[Debugging](features/debugging.md#which-executable-is-debugged).

### Breakpoints are not hit

- Build in debug mode: `:SwiftBuild` (not `release`).
- The program starts only after `:SwiftDebugCommand run`.
- Send `:SwiftDebugCommand breakpoint list` to see what LLDB has.

### A key does something unexpected in Swift buffers

The LSP `on_attach` maps `<leader>f`, `<leader>q`, `<leader>e`, `gr` and
others in Swift buffers. See [Keymaps](keymaps.md#change-or-remove-the-defaults)
to remove the ones that clash with yours.

### Swift version mismatch

`:checkhealth swift` reports `Version mismatch!` when the installed Swift does
not match `.swift-version`. Install and select the required version, for
example with `swiftly install <version>` and `swiftly use <version>`.

## FAQ

### Do I need nvim-dap?

No. The debugger talks to LLDB directly. When nvim-dap is installed, an
adapter and a configuration are registered as a convenience; see
[Debugging](features/debugging.md#nvim-dap).

### Does it work on Linux?

Yes, everything except the [Xcode](features/xcode.md) commands.

### How do I run one test?

```vim
:SwiftTest --filter MyTests.testLogin
```

### How do I turn a feature off?

Set its `enabled` to `false`; see [Configuration](configuration.md).

### Where did the LuaSnip integration go?

It was removed. Snippets ship as a VSCode-format file that any engine loads;
see [Snippets](features/snippets.md).

### Where did the statusline helpers go?

The formatted helpers were removed in favor of the plain data of
`require("swift").status()`; see [Statusline](features/statusline.md).
