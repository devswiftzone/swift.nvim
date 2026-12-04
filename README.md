# swift.nvim

A modular Neovim plugin for Swift development: sourcekit-lsp, build/run/test,
formatting, linting, an LLDB debugger, snippets and statusline data, each of
which you can turn off on its own.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Features

- [Project detection](docs/getting-started.md#open-a-project): Swift packages, `.xcodeproj` and `.xcworkspace`.
- [LSP](docs/features/lsp.md): sourcekit-lsp configured for you, with inlay hints.
- [Build and run](docs/features/build-and-run.md): `swift build/run/test` with live output and target selection.
- [Formatting](docs/features/formatting.md): swift-format or swiftformat, optionally on save.
- [Linting](docs/features/linting.md): asynchronous SwiftLint diagnostics as you type, with auto-fix.
- [Debugging](docs/features/debugging.md): LLDB driven from Neovim, no nvim-dap required.
- [Xcode](docs/features/xcode.md): build schemes and open projects in Xcode (macOS).
- [Snippets](docs/features/snippets.md): 50 VSCode-format snippets for any snippet engine.
- [Statusline](docs/features/statusline.md): `require("swift").status()` data for any statusline.

## Requirements

Neovim 0.10+ and a Swift toolchain (with `sourcekit-lsp`). Formatters,
SwiftLint and the rest are optional; see
[Installation](docs/installation.md#requirements).

## Install

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "devswiftzone/swift.nvim",
  ft = "swift",
  opts = {},
}
```

With any other plugin manager, install `devswiftzone/swift.nvim` and call:

```lua
require("swift").setup()
```

Instructions for vim.pack, packer, vim-plug and local checkouts are in
[Installation](docs/installation.md).

Then check everything is in place:

```vim
:checkhealth swift
```

## Documentation

Inside Neovim: `:help swift.nvim`. In a terminal: `man ./man/swift.nvim.7`
(see [reading the docs offline](docs/installation.md#read-the-documentation-offline)).

The documentation lives in [`docs/`](docs/README.md):

- [Installation](docs/installation.md)
- [Getting started](docs/getting-started.md)
- [Configuration](docs/configuration.md)
- [Commands](docs/commands.md)
- [Keymaps](docs/keymaps.md)
- [Troubleshooting](docs/troubleshooting.md)

Ready-to-use configurations are in [`examples/`](examples/).

## Contributing

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md). For help,
read [SUPPORT.md](SUPPORT.md); to report a vulnerability, follow
[SECURITY.md](SECURITY.md). This project follows the
[Code of Conduct](CODE_OF_CONDUCT.md).

## License

MIT; see [LICENSE](LICENSE).
