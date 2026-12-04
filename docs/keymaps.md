# Keymaps

swift.nvim sets no global keymaps. It maps keys in buffers where
sourcekit-lsp attaches, and `q` closes its own build output and debug
windows. Build, run, test and debug have commands only; map them yourself
with the recipe below.

## LSP buffer keymaps

The default `on_attach` sets these normal-mode keymaps (buffer-local) and
`omnifunc`:

| Key | Action |
|-----|--------|
| `gd` | `vim.lsp.buf.definition` |
| `gD` | `vim.lsp.buf.declaration` |
| `K` | `vim.lsp.buf.hover` |
| `gi` | `vim.lsp.buf.implementation` |
| `gr` | `vim.lsp.buf.references` |
| `<C-k>` | `vim.lsp.buf.signature_help` |
| `<leader>ca` | `vim.lsp.buf.code_action` (normal and visual) |
| `<leader>rn` | `vim.lsp.buf.rename` |
| `<leader>f` | `vim.lsp.buf.format({ async = true })` |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>e` | `vim.diagnostic.open_float` |
| `<leader>q` | `vim.diagnostic.setloclist` |

It also enables inlay hints when `lsp.inlay_hints` is `true` and creates a
buffer-local `:SwiftToggleInlayHints`.

Note that `<leader>f` formats through sourcekit-lsp, not through
[`:SwiftFormat`](features/formatting.md).

## Change or remove the defaults

Your `lsp.on_attach` runs after the defaults, so anything it maps wins. To
free a key another plugin uses, delete the mapping there:

```lua
require("swift").setup({
  features = {
    lsp = {
      on_attach = function(client, bufnr)
        -- keep <leader>q and <leader>f for your own global mappings
        pcall(vim.keymap.del, "n", "<leader>q", { buffer = bufnr })
        pcall(vim.keymap.del, "n", "<leader>f", { buffer = bufnr })

        -- format with the configured formatter instead
        vim.keymap.set("n", "<leader>f", "<cmd>SwiftFormat<cr>", { buffer = bufnr })
      end,
    },
  },
})
```

The defaults cannot be switched off with an option. To skip them entirely,
disable the plugin's LSP (`features.lsp.enabled = false`) and configure
sourcekit-lsp yourself.

## Recipe keymaps

An example set for the commands. Adjust the prefix to avoid clashes with your
configuration.

```lua
local map = function(lhs, cmd, desc)
  vim.keymap.set("n", lhs, "<cmd>" .. cmd .. "<cr>", { desc = desc })
end

map("<leader>bb", "SwiftBuild", "Swift: build")
map("<leader>bR", "SwiftBuild release", "Swift: build release")
map("<leader>br", "SwiftRun", "Swift: run")
map("<leader>bt", "SwiftTest", "Swift: test")
map("<leader>bc", "SwiftClean", "Swift: clean")
map("<leader>bq", "SwiftBuildClose", "Swift: close output")
map("<leader>ts", "SwiftSelectTarget", "Swift: select target")
map("<leader>tl", "SwiftTargets", "Swift: list targets")
map("<leader>sf", "SwiftFormat", "Swift: format")
map("<leader>sl", "SwiftLint", "Swift: lint")

map("<F5>", "SwiftDebugContinue", "Debug: continue")
map("<F9>", "SwiftBreakpointToggle", "Debug: toggle breakpoint")
map("<F10>", "SwiftDebugStepOver", "Debug: step over")
map("<F11>", "SwiftDebugStepInto", "Debug: step into")
map("<S-F11>", "SwiftDebugStepOut", "Debug: step out")
```

<!-- panvimdoc-ignore-start -->

Next: [LSP](features/lsp.md)

<!-- panvimdoc-ignore-end -->
