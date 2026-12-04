# docs-wiki
Objective: rebuild swift.nvim's documentation as a docs/ wiki (install + usage), removing duplication.
Branch: feat/engine-agnostic-snippets-status-api. Delivery: ask-on-risk. Checks: link/anchor check, option/command check against code, `:helptags doc`.

## Specs
- S1: "recontruye la doc quitando todo lo duplicado y creando una wiki de la documuntacion del proyecto como installar y como usarlo"
- S2: Location chosen by the user: "Carpeta docs/ (Recommended)" — markdown pages in docs/ inside the repo, versioned with the code; README stays short and links to docs/.
- S3: Every documented option, default, command and keymap must match the code (lua/swift/core/config.lua, feature modules' setup defaults, registered :Swift* commands, lsp default_on_attach).
- S4: "tambien crear en soporte para man pages" + answer "las dos cosas que dices": (a) a man page swift.nvim(7) generated from the docs, installable in ~/.local/share/man (`man swift.nvim`); (b) the whole wiki available in Neovim with :help, generated from docs/.
- S5 (decision): docs/ is the single source. scripts/gen-docs.sh concatenates the pages in order and generates doc/swift.nvim.txt (panvimdoc, command tags via --doc-mapping) and man/swift.nvim.7 (pandoc). The hand-written doc/swift.txt is replaced by the generated file. .github/workflows/docs.yml (today: panvimdoc from DOCUMENTATION.md, auto-commit on main) is switched to the script.

## Tasks
- [x] T1 (S1-S4) write docs/ pages, slim README, remove DOCUMENTATION.md and SNIPPETS.md, fix links (CONTRIBUTING, SUPPORT, CHANGELOG Unreleased note). Route: delegated (Writer trigger b: long-session context backstop; the parent context is past the advisory budget).
- [x] T2 (S4,S5) pandoc 3.14 + scripts/gen-docs.sh + man/ + CI workflow. Route: inline (parallel with T1, disjoint files). Risk: item 5 (CI).
- [x] T3 (S3) parent verification: option/command/link checks, :help tags, man rendering. Route: inline.

## Log
- L1 (user, verbatim): "recontruye la doc quitando todo lo duplicado y creando una wiki de la documuntacion del proyecto como installar y como usarlo"
- L2 (user choice): "Carpeta docs/ (Recommended)".
- L3: current docs: README.md 353, DOCUMENTATION.md 1685, SNIPPETS.md 279, doc/swift.txt 392 lines. Install, quick start, requirements, config and commands repeated across README and DOCUMENTATION; DOCUMENTATION repeats config blocks 3 times.
- L4 (user, verbatim): "tambien crear en soporte para man pages"; clarification answer: "las dos cosas que dices".
- L5: found .github/workflows/docs.yml generating vimdoc from DOCUMENTATION.md; must move with S5 or CI breaks.
- L6: T1 writer report: 15 pages (1606 lines) in docs/, README 353->76, DOCUMENTATION.md and SNIPPETS.md removed; its checks: 114 links 0 broken, 39/39 commands, 82 option keys 0 unknown. Corrections vs old docs: Neovim >= 0.10 (vim.system), :SwiftTest uses --filter, :SwiftDebug needs `:SwiftDebugCommand run`. preview_panel documented as experimental (stub). Found bugs: linter.setup() leaked global `excluded` (fixed 7ccadc6, RED/GREEN); parse_xcode_targets reads wrong fields (pre-existing, not fixed, docs say targets are SPM-only).
- L7: T2 pandoc 3.14 + panvimdoc 017d3ac pinned in scripts/gen-docs.sh; doc/swift.txt replaced by generated doc/swift.nvim.txt (39 *:Swift* tags; :help :SwiftBuild/:SwiftLint/swift.nvim-configuration resolve); man/swift.nvim.7 renders 1592 lines, 0 troff warnings after `.ad l` + groff-only `.warn 0`. `man swift.nvim` needs ~/.local/share/man in MANPATH on this machine (MANPATH is set explicitly) — documented. CI: docs.yml regenerates on main; ci.yml runs --check on PRs.
- L8: T3 parent checks: 115 links 0 broken; every :Swift* in docs exists; suite 9 spec files green; stylua clean; gen-docs --check ok.
