# Installation

Install a Swift toolchain, add the plugin with your plugin manager, call
`require("swift").setup()`, then run `:checkhealth swift`.

## Requirements

| Tool | Needed for | Notes |
|------|-----------|-------|
| Neovim 0.10+ | Everything | The plugin runs external tools with `vim.system()`, added in 0.10. On 0.11+ the LSP uses the native `vim.lsp.config`. |
| Swift toolchain | Build, run, test, targets | Provides `swift`, `sourcekit-lsp` and `lldb`. |
| sourcekit-lsp | [LSP](features/lsp.md) | Ships with the toolchain and with Xcode. |
| nvim-lspconfig | LSP on Neovim 0.10 only | Not used on Neovim 0.11+. |
| swift-format or swiftformat | [Formatting](features/formatting.md) | Optional. swift-format is preferred when both are installed. |
| SwiftLint | [Linting](features/linting.md) | Optional. |
| lldb | [Debugging](features/debugging.md) | Ships with the toolchain. |
| lldb-dap and nvim-dap | nvim-dap integration | Optional; only when you debug through nvim-dap. |
| Xcode command line tools | [Xcode](features/xcode.md) | macOS only; provides `xcodebuild`. |
| nvim-cmp, telescope.nvim | Optional integrations | `cmp_nvim_lsp` capabilities and the Telescope pickers. |
| A snippet engine | [Snippets](features/snippets.md) | Optional; any engine that loads VSCode-format snippets. |

### Install the Swift toolchain

Follow the official instructions at <https://www.swift.org/install/>. On
Linux and macOS the recommended installer is
[swiftly](https://github.com/swiftlang/swiftly), which also lets you switch
versions:

```bash
swiftly install latest
swift --version
sourcekit-lsp --help
```

On macOS, Xcode or `xcode-select --install` also provides the toolchain.

If the project has a `.swift-version` file, `:checkhealth swift` and
`:SwiftValidateEnvironment` compare it with the installed version.

### Install the optional tools

```bash
# macOS (Homebrew)
brew install swift-format swiftformat swiftlint
```

On Linux, install them from their release pages or build them with
`swift build`. Recent Swift toolchains include `swift-format`.

## Install the plugin

The plugin does nothing until you call `require("swift").setup()`. With no
arguments it uses the defaults described in [Configuration](configuration.md).

### lazy.nvim

```lua
{
  "devswiftzone/swift.nvim",
  ft = "swift",
  opts = {}, -- passed to require("swift").setup()
}
```

With LazyVim, put that spec in `~/.config/nvim/lua/plugins/swift.lua` and
wrap it in `return { ... }`.

### vim.pack (Neovim 0.12)

```lua
vim.pack.add({ "https://github.com/devswiftzone/swift.nvim" })
require("swift").setup()
```

### packer.nvim

```lua
use({
  "devswiftzone/swift.nvim",
  ft = "swift",
  config = function()
    require("swift").setup()
  end,
})
```

### vim-plug

```vim
Plug 'devswiftzone/swift.nvim'

" after plug#end()
lua require("swift").setup()
```

### Local checkout

To work on the plugin itself, load a clone instead of the published version.
With lazy.nvim:

```lua
{
  dir = "~/projects/swift.nvim",
  ft = "swift",
  opts = {},
}
```

Without a plugin manager, prepend the clone to the runtimepath:

```lua
vim.opt.rtp:prepend(vim.fn.expand("~/projects/swift.nvim"))
require("swift").setup()
```

## Verify the installation

```vim
:checkhealth swift
```

The check reports:

- whether the plugin and its configuration load, and which features are
  enabled;
- the Swift compiler, its version, the `.swift-version` requirement and
  whether `swiftly` is installed;
- the detected project in the current directory;
- sourcekit-lsp, whether the client is active, and whether native
  `vim.lsp.config` or nvim-lspconfig is used;
- swift-format or swiftformat, their config file, and SwiftLint;
- on macOS, `xcodebuild` and the Xcode command line tools;
- the snippet file and how many snippets it holds;
- the LLDB path and whether a debug session is running.

To keep the check fast it does not list targets or run `swiftly list`; use
`:SwiftTargets` and `:SwiftVersionInfo` for those.

## Read the documentation offline

This documentation is also shipped as Neovim help and as a man page, both
generated from these pages.

- In Neovim: `:help swift.nvim`, or a command directly, e.g. `:help :SwiftBuild`.
  Plugin managers generate the help tags; with a local checkout run
  `:helptags doc`.
- In a terminal: `man swift.nvim`. Install the page from a checkout with
  `scripts/gen-docs.sh --install-man`, which copies it to
  `~/.local/share/man/man7`. If `man` does not find it, that directory is not
  in your man path: add `export MANPATH="$HOME/.local/share/man:$MANPATH"`
  to your shell profile, or read the file directly with
  `man ./man/swift.nvim.7`.

<!-- panvimdoc-ignore-start -->

Next: [Getting started](getting-started.md)

<!-- panvimdoc-ignore-end -->
