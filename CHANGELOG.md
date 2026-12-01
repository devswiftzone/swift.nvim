# Changelog

All notable changes to swift.nvim are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
versions with `vMAJOR.MINOR.PATCH` tags (0.0.x tags legacy, kept un-prefixed).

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
