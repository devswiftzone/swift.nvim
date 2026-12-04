# LSP

swift.nvim configures sourcekit-lsp for Swift buffers during `setup()`. You
do not need to configure the server yourself.

## How the client is set up

- **Neovim 0.11+**: the plugin defines `vim.lsp.config["sourcekit"]` and calls
  `vim.lsp.enable("sourcekit")`. nvim-lspconfig is not used.
- **Neovim 0.10**: it calls `require("lspconfig").sourcekit.setup()`, so
  nvim-lspconfig must be installed.

The client is named `sourcekit`. `sourcekit-lsp` is looked up in this order:
`lsp.sourcekit_path`, `xcrun --find sourcekit-lsp` (macOS), `$PATH`,
`/usr/bin`, `/usr/local/bin`, `/opt/homebrew/bin`. When none is found the
plugin warns and skips the LSP.

## Project root

For each file the root is the nearest directory that contains
`Package.swift`, a `*.xcodeproj` or a `*.xcworkspace`; then the root found by
project detection; then the nearest `.git`. On Neovim 0.11+ a file outside any
of these uses its own directory. Set `lsp.root_dir` to replace this logic.

## Completion

Capabilities come from `vim.lsp.protocol.make_client_capabilities()`, extended
with `cmp_nvim_lsp.default_capabilities()` when nvim-cmp's LSP source is
installed. Pass `lsp.capabilities` to use your own, for example blink.cmp's
`require("blink.cmp").get_lsp_capabilities()`.

## Inlay hints

On Neovim 0.10+ inlay hints are enabled on attach when `lsp.inlay_hints` is
`true` and the server supports them. `:SwiftToggleInlayHints` toggles them
per buffer.

## Keymaps

The client's `on_attach` maps `gd`, `K`, `<leader>ca` and others; see
[Keymaps](../keymaps.md) for the list and how to change it.

## Configure the server yourself

Set `lsp.auto_setup = false` to keep the plugin from starting the client, then
build on its settings:

```lua
local swift_lsp = require("swift.features.lsp")
vim.lsp.config("sourcekit", swift_lsp.get_lsp_config())
vim.lsp.enable("sourcekit")
```

`get_lsp_config()` returns `cmd`, `filetypes`, `root_dir`, `on_attach`,
`capabilities` and `settings` as resolved from your options. All options are
listed in [Configuration](../configuration.md#lsp).
