# swift.nvim

swift.nvim is a modular Neovim plugin for Swift development. It detects Swift
Package Manager and Xcode projects, configures sourcekit-lsp, builds, runs and
tests packages with live output, formats with swift-format or swiftformat,
lints with SwiftLint, debugs with LLDB, ships engine-agnostic snippets and
exposes plain status data for any statusline. Every feature can be turned off
on its own.

<!-- panvimdoc-ignore-start -->

## Pages

| Page | What you find there |
|------|---------------------|
| [Installation](installation.md) | Requirements, plugin managers, `:checkhealth swift` |
| [Getting started](getting-started.md) | First session and everyday workflows |
| [Configuration](configuration.md) | Every option with its type, default and effect |
| [Commands](commands.md) | Every `:Swift*` command |
| [Keymaps](keymaps.md) | LSP buffer keymaps and recipe keymaps |
| [LSP](features/lsp.md) | sourcekit-lsp setup, root detection, inlay hints |
| [Build and run](features/build-and-run.md) | `swift build/run/test`, targets |
| [Formatting](features/formatting.md) | swift-format and swiftformat |
| [Linting](features/linting.md) | SwiftLint diagnostics and auto-fix |
| [Debugging](features/debugging.md) | Built-in LLDB session and nvim-dap |
| [Xcode](features/xcode.md) | Schemes and `xcodebuild` (macOS) |
| [Snippets](features/snippets.md) | Bundled VSCode-format snippets |
| [Statusline](features/statusline.md) | `require("swift").status()` |
| [Troubleshooting](troubleshooting.md) | Common problems and FAQ |

Start with [Installation](installation.md).

<!-- panvimdoc-ignore-end -->
