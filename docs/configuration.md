# Configuration

Call `require("swift").setup(opts)` once. Every key is optional: your table is
deep-merged over the defaults below, so set only what you change. This page is
the only full reference; feature pages link here.

## Minimal setup

```lua
require("swift").setup()
```

Turn a feature off with `enabled = false`:

```lua
require("swift").setup({
  features = {
    linter = { enabled = false },
    xcode = { enabled = false },
  },
})
```

## Defaults

```lua
require("swift").setup({
  enabled = true,
  log_level = "info",
  features = {
    project_detector = {
      enabled = true,
      auto_detect = true,
      show_notification = true,
      cache_results = true,
    },
    build_runner = {
      enabled = true,
      auto_save = true,
      show_output = true,
      output_position = "botright",
      output_height = 15,
      close_on_success = false,
      focus_on_open = false,
    },
    lsp = {
      enabled = true,
      auto_setup = true,
      sourcekit_path = nil,
      inlay_hints = true,
      semantic_tokens = true,
      on_attach = nil,
      capabilities = nil,
      cmd = nil,
      root_dir = nil,
      filetypes = { "swift" },
      settings = {},
    },
    formatter = {
      enabled = true,
      tool = nil,
      format_on_save = false,
      config_file = nil,
      swift_format_path = nil,
      swiftformat_path = nil,
    },
    linter = {
      enabled = true,
      swiftlint_path = nil,
      lint_on_save = true,
      lint_on_change = true,
      debounce_ms = 500,
      auto_fix = false,
      config_file = nil,
    },
    xcode = {
      enabled = true,
      default_scheme = nil,
      default_simulator = nil,
      show_output = true,
      output_position = "botright",
      output_height = 15,
      focus_on_open = false,
    },
    target_manager = {
      enabled = true,
      cache_timeout = 60,
    },
    snippets = {
      enabled = true,
    },
    debugger = {
      enabled = true,
      lldb_path = nil,
      signs = {
        breakpoint = "●",
        current_line = "➤",
      },
      colors = {
        breakpoint = "DiagnosticError",
        current_line = "DiagnosticInfo",
      },
      window = {
        position = "bottom",
        size = 15,
      },
      auto_setup = true,
      stop_on_entry = false,
      show_console = true,
      wait_for_debugger = false,
    },
    preview_panel = {
      enabled = true,
      position = "right",
      width = 40,
      auto_open = false,
      server_port = 8080,
      open_browser = true,
    },
  },
})
```

## Options

Every feature table accepts `enabled` (boolean, default `true`). When it is
`false` the feature is not loaded and its commands do not exist.

### Top level

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `enabled` | boolean | `true` | Not read by the current code. |
| `log_level` | string | `"info"` | Not read by the current code; messages always go through `vim.notify`. |

### project_detector

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `auto_detect` | boolean | `true` | Detect on `BufEnter`/`BufNewFile` of `*.swift` and on `DirChanged`. |
| `show_notification` | boolean | `true` | Notify the detected project's type and name. |
| `cache_results` | boolean | `true` | Cache the result per directory. |

### build_runner

See [Build and run](features/build-and-run.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `auto_save` | boolean | `true` | Run `:wall` before each command. |
| `show_output` | boolean | `true` | Open the output split. |
| `output_position` | string | `"botright"` | Split modifier used to open the output window. |
| `output_height` | number | `15` | Output window height. |
| `close_on_success` | boolean | `false` | Close the output window one second after a successful command. |
| `focus_on_open` | boolean | `false` | Move the cursor into the output window. |

### lsp

See [LSP](features/lsp.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `auto_setup` | boolean | `true` | Register and enable the `sourcekit` client during `setup()`. |
| `sourcekit_path` | string | `nil` | Path to `sourcekit-lsp`; detected when `nil`. |
| `inlay_hints` | boolean | `true` | Enable inlay hints on attach (Neovim 0.10+). |
| `semantic_tokens` | boolean | `true` | No effect: Neovim handles semantic tokens itself. |
| `on_attach` | function | `nil` | `function(client, bufnr)` called after the default keymaps are set. |
| `capabilities` | table | `nil` | Client capabilities; default comes from `make_client_capabilities()`, extended by `cmp_nvim_lsp` when installed. |
| `cmd` | table | `nil` | Server command; default `{ sourcekit_path }`. |
| `root_dir` | function | `nil` | Root resolver, passed through unchanged. On 0.11+ its signature is `function(bufnr, on_dir)`. |
| `filetypes` | table | `{ "swift" }` | Filetypes the client attaches to. |
| `settings` | table | `{}` | Sent to the server as `settings`. |

### formatter

See [Formatting](features/formatting.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `tool` | string | `nil` | `"swift-format"` or `"swiftformat"`; detected when `nil` (swift-format first). |
| `format_on_save` | boolean | `false` | Format `*.swift` buffers on `BufWritePre`. |
| `config_file` | string | `nil` | Formatter config; otherwise `.swift-format` or `.swiftformat` found upwards. |
| `swift_format_path` | string | `nil` | Path to `swift-format`; detected when `nil`. |
| `swiftformat_path` | string | `nil` | Path to `swiftformat`; detected when `nil`. |

### linter

See [Linting](features/linting.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `swiftlint_path` | string | `nil` | Path to `swiftlint`; detected when `nil`. |
| `lint_on_save` | boolean | `true` | Lint after `:write`, asynchronously. |
| `lint_on_change` | boolean | `true` | Lint the unsaved buffer on `BufReadPost`, `InsertLeave` and `TextChanged`. |
| `debounce_ms` | number | `500` | Delay after the last edit before `lint_on_change` runs. |
| `auto_fix` | boolean | `false` | On save, run `swiftlint lint --fix` instead of a plain lint (needs `lint_on_save`). |
| `config_file` | string | `nil` | SwiftLint config; otherwise `.swiftlint.yml` or `.swiftlint.yaml` found upwards. |

### xcode

See [Xcode](features/xcode.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `default_scheme` | string | `nil` | Scheme for `:SwiftXcodeBuild` without an argument. |
| `default_simulator` | string | `nil` | Not read by the current code. |
| `show_output` | boolean | `true` | Open the build output split. |
| `output_position` | string | `"botright"` | Split modifier for the output window. |
| `output_height` | number | `15` | Output window height. |
| `focus_on_open` | boolean | `false` | Move the cursor into the output window. |

### target_manager

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `cache_timeout` | number | `60` | Not read: the target cache lifetime is fixed at 60 seconds. |

### snippets

Only `enabled`, which controls `:SwiftSnippets`. Snippet engines load the
snippet file on their own; see [Snippets](features/snippets.md).

### debugger

See [Debugging](features/debugging.md).

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `lldb_path` | string | `nil` | Path to `lldb`; detected when `nil`. |
| `signs.breakpoint` | string | `"●"` | Breakpoint sign text. |
| `signs.current_line` | string | `"➤"` | Current-line sign text. |
| `colors.breakpoint` | string | `"DiagnosticError"` | Highlight group of the breakpoint sign. |
| `colors.current_line` | string | `"DiagnosticInfo"` | Highlight group of the current-line sign. |
| `window.position` | string | `"bottom"` | Debug output window: `"bottom"`, `"right"` or `"float"`. |
| `window.size` | number | `15` | Height (bottom) or width (right); ignored by `"float"`. |
| `auto_setup` | boolean | `true` | Not read by the current code. |
| `stop_on_entry` | boolean | `false` | Not read by the current code. |
| `show_console` | boolean | `true` | Not read by the current code. |
| `wait_for_debugger` | boolean | `false` | Not read by the current code. |

### preview_panel (experimental)

The preview panel is a prototype: it lists `#Preview` blocks, but the static
and interactive previews it opens are placeholders. Turn it off with
`enabled = false` if you do not want `:SwiftPreviewPanel`.

| Option | Type | Default | Effect |
|--------|------|---------|--------|
| `position` | string | `"right"` | `"right"`, `"left"` or `"bottom"`. |
| `width` | number | `40` | Panel width (height for `"bottom"`). |
| `auto_open` | boolean | `false` | Not read by the current code. |
| `server_port` | number | `8080` | Port opened in the browser by the interactive mode. |
| `open_browser` | boolean | `true` | Open the browser in the interactive mode. |

## Examples

Ready-made configurations live in
[`examples/`](https://github.com/devswiftzone/swift.nvim/tree/main/examples):
`minimal-config.lua`, `lazyvim-config.lua`, `advanced-config.lua`,
`debugger-config.lua`, `local-dev-config.lua` and `statusline.lua`.

<!-- panvimdoc-ignore-start -->

Next: [Commands](commands.md)

<!-- panvimdoc-ignore-end -->
