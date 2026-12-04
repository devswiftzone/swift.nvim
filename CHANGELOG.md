# Changelog

All notable changes to swift.nvim are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
versions with `vMAJOR.MINOR.PATCH` tags (0.0.x tags legacy, kept un-prefixed).

## [Unreleased]

## [v0.2.0] — 2026-12-04

### Removed (breaking)
- Formatted statusline helpers in `target_manager`: `get_statusline_info()`,
  `get_lualine_parts()`, `statusline_simple()` and `statusline_detailed()`.
  Use `require("swift").status()` instead.
- LuaSnip integration: `features.snippets` no longer loads snippets into
  LuaSnip, the `lua/swift/snippets` module is gone, and the
  `:SwiftSnippetsInfo` command and the `notify_on_load` / `warn_if_missing`
  options were removed.

### Added
- `require("swift").status()`: plain data for any statusline or keymap —
  project (name, type, root), current target (name, type, selected, count),
  last command state with whole-project error/warning counts, and LSP
  diagnostic counts for open Swift buffers. `User SwiftStatusChanged` fires
  when a target is selected or a command starts/finishes. See
  `:h swift-status` and `examples/statusline.lua` (replaces
  `examples/lualine-integration.lua`).

### Changed
- SwiftLint runs while you edit: with `linter.lint_on_change` (default on) the
  unsaved buffer is linted through `swiftlint lint --use-stdin` on
  `BufReadPost`, `InsertLeave` and `TextChanged`, debounced by
  `linter.debounce_ms` (500). Lint on save is now asynchronous instead of
  blocking up to 5 s, and still notifies its summary; results for outdated
  text or superseded runs are dropped. `:SwiftLint` is unchanged.
- Snippets ship as `snippets/swift.json` (VSCode format) declared in
  `package.json`. Any engine that loads that format from the runtimepath
  (mini.snippets `gen_loader.from_lang()`, LuaSnip `from_vscode`) picks them
  up. `require("swift.features.snippets").get_snippets()` returns them as data.

- `:SwiftBuild` builds only the target picked with `:SwiftSelectTarget`
  (`--target <name>`); without a selection it still builds the whole package.
  `:SwiftRun` runs the current target when it is executable
  (`swift run <name>`).
- The build runner records the last command's state (status, kind, target,
  exit code, duration, unique error and warning counts) in
  `require("swift.features.build_runner").get_state()` and fires
  `User SwiftStatusChanged` when a command starts and ends.

- `target_manager.get_targets()` no longer blocks once targets are cached:
  when the 60 s cache expires in an SPM project it returns the previous list
  and refreshes it in the background (`swift package dump-package` via
  `vim.system`), firing `User SwiftStatusChanged` when done. Statuslines that
  call `require("swift").status()` on every redraw no longer stall. New
  `parse_dump_package(json)` and `parse_spm_manifest(path)` helpers.
- Documentation moved to a wiki in `docs/` (installation, getting started,
  configuration, commands, keymaps, one page per feature, troubleshooting);
  `README.md` is now a short overview. `DOCUMENTATION.md` and `SNIPPETS.md`
  were removed.

### Fixed
- Neovim froze when a terminal window (e.g. a television/fzf picker) was
  current and a statusline called `require("swift").status()`: the terminal
  buffer name (`term://...`) was used as a directory and
  `find_file_upwards` looped forever at `"."`. Non-file buffers now use the
  cwd, and upward searches stop when the parent no longer changes.
- Opening a Swift package no longer freezes Neovim for up to 5 s: the first
  target lookup read `swift package dump-package` synchronously, which waits
  while a build or sourcekit-lsp's index build holds the `.build` lock. It now
  answers from `Package.swift` and refreshes with dump-package in the
  background.
- SwiftLint honors `excluded:` from `.swiftlint.yml`: `:SwiftLint` passes
  `--force-exclude`, and the buffer lint (which reads stdin and so ignores
  paths) asks swiftlint once per file whether it is excluded; saving
  `.swiftlint.yml` re-checks. Buffers not yet written are always linted.
- A failing swiftlint (crash, signal such as an unreadable `--config`,
  timeout, bad option) no longer clears the lint diagnostics: the last good
  ones stay and a single "SwiftLint failed: <reason>" warning is shown until
  a lint succeeds again.
- Build runner: a command whose job cannot start (`jobstart` returns 0 or -1)
  now ends as `failed` with exit code -1 instead of staying `running`, and
  an older command that exits after a newer one no longer overwrites the
  newer command's state.
- A target selected in another project is ignored (`get_selected_target()`
  validates it against the current project's targets), so `:SwiftBuild` no
  longer passes a foreign `--target`.
- LSP `find_root` no longer needs `vim.fs.root` (Neovim 0.10+); it walks up
  with `vim.fs.parents`, available since 0.8.
- An error in a `User SwiftStatusChanged` listener is reported as a warning
  and never aborts the command that fired it.
- LSP no longer crashes on Neovim 0.11+ with `path: expected string, got
  number`: the default `root_dir` now uses the `(bufnr, on_dir)` signature
  that `vim.lsp.config` calls, and resolves the root from the buffer's path
  (`Package.swift`, `.xcodeproj`, `.xcworkspace`, then `.git`). New
  `require("swift.features.lsp").find_root(path)`.

## [v0.1.0] — 2026-12-01

### Added
- **Swift live preview panel** with HTMLKit support (#17).
- Test suite for `target_manager` (35 specs) and `build_runner` (29 specs),
  joining the existing preview_parser and project_detector specs; all run in
  CI on Linux stable/nightly and macOS with plenary.nvim (#20).

### Changed
- LSP setup uses the native `vim.lsp.config` / `vim.lsp.enable` APIs on
  Neovim 0.11+; nvim-lspconfig remains the fallback on older versions
  (#18). Removes the nvim-lspconfig deprecation warning on every startup.
- Migrated the remaining deprecated Neovim 0.11 APIs: `nvim_buf_set_option`
  → `nvim_set_option_value`, `[d`/`]d` mappings → `vim.diagnostic.jump`
  (with a guarded fallback for 0.9/0.10), and a version-aware
  nvim-lspconfig check in checkhealth (#19).

### Fixed
- `project_detector.find_pattern_upwards` no longer blocks on globs
  (replaced `vim.fn.glob` with `vim.uv.fs_scandir`) (#15).
- checkhealth no longer hangs: the `xcrun --find` probe got a timeout (#13).
- CI: labeler config format and markdown-link-check token (#18-adjacent CI fixes).

## [0.0.5] — legacy

Latest of the legacy 0.0.x series: glob-blocking fix merged (#15). See git
history (tags `0.0.1`..`0.0.4` and earlier) for prior releases.

[keepachangelog]: https://keepachangelog.com/en/1.1.0/
