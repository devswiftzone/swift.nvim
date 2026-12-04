# Formatting

`:SwiftFormat` formats the current buffer with
[swift-format](https://github.com/swiftlang/swift-format) or
[SwiftFormat](https://github.com/nicklockwood/SwiftFormat).

## Which formatter runs

| `formatter.tool` | Formatter |
|------------------|-----------|
| `nil` (default) | swift-format if found, otherwise swiftformat |
| `"swift-format"` | swift-format |
| `"swiftformat"` | swiftformat |

Executables are found through `swift_format_path` / `swiftformat_path`, then
`$PATH`, `/usr/local/bin` and `/opt/homebrew/bin`.

## How each formatter is called

| | swift-format | swiftformat |
|-|--------------|-------------|
| Input | Buffer text on stdin; the buffer need not be saved | Saves the buffer, formats the file, reloads it |
| Config file | `config_file`, else `.swift-format` found upwards | `config_file`, else `.swiftformat` found upwards |
| Selection | `:SwiftFormatSelection` formats the selected lines (`--offsets`) | Formats the whole buffer |
| Timeout | 5 seconds | 5 seconds |

A failure is reported with the formatter's error output; the buffer is left
unchanged.

## Format on save

```lua
require("swift").setup({
  features = { formatter = { format_on_save = true } },
})
```

This formats `*.swift` buffers on `BufWritePre`.

The LSP keymap `<leader>f` formats through sourcekit-lsp instead; see
[Keymaps](../keymaps.md) to point it at `:SwiftFormat`.

Options: [Configuration](../configuration.md#formatter).
