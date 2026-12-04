# Linting

swift.nvim runs [SwiftLint](https://github.com/realm/SwiftLint) and shows its
results as diagnostics (namespace `swiftlint`, source `swiftlint`), next to
the LSP's.

## When it lints

| Trigger | Option | What is linted |
|---------|--------|----------------|
| `BufReadPost`, `InsertLeave`, `TextChanged` | `lint_on_change` | The unsaved buffer text, after `debounce_ms` without edits |
| `BufWritePost` | `lint_on_save` | The buffer, with a summary notification |
| `:SwiftLint` | | The saved file, synchronously, with a summary notification |

Automatic lints are asynchronous: they send the buffer text to
`swiftlint lint --use-stdin`, so Neovim never waits for SwiftLint. A new lint
cancels the one still running for the same buffer, and a result for text that
changed in the meantime is discarded.

## Configuration file and exclusions

SwiftLint's config is `linter.config_file`, otherwise `.swiftlint.yml` or
`.swiftlint.yaml` found upwards.

Text sent on stdin has no path, so SwiftLint cannot apply the `excluded:`
list of `.swiftlint.yml` to it. Before the first automatic lint of a file,
swift.nvim asks SwiftLint once whether the file is excluded
(`swiftlint lint --force-exclude <file>`). Excluded files get no SwiftLint
diagnostics. The answer is remembered per file and forgotten when you save a
`.swiftlint.yml` or `.swiftlint.yaml`. Files not yet written to disk cannot be
checked and are linted.

## When SwiftLint fails

SwiftLint exits with 0 (no issues or warnings only) or 2 (errors). Any other
result, such as a crash, an invalid configuration or a timeout (10 seconds),
keeps the last diagnostics in place and warns once per buffer with the last
line of SwiftLint's error output. The warning is shown again only after a
successful lint.

## Auto-fix

`:SwiftLintFix` saves the buffer, runs `swiftlint lint --fix` on the file,
reloads it and lints again to show what is left.

With `auto_fix = true`, saving runs the same fix instead of a plain lint
(this requires `lint_on_save = true`).

Options: [Configuration](../configuration.md#linter).
