# engine-agnostic-snippets-status-api

Drop LuaSnip, ship snippets in an engine-agnostic format, and replace the statusline helpers with a general status API; fix LSP root_dir on Neovim 0.11+.
Branch: feat/engine-agnostic-snippets-status-api · Delivery: ask-on-risk, released as a major version tag · Runner: plenary busted (`nvim --headless -u tests/minimal_init.lua -c "PlenaryBustedDirectory tests/ { minimal_init = 'tests/minimal_init.lua' }"`)

## Specs

- S1: "primero quiero quitar luasnippet" — remove the LuaSnip dependency and integration code.
- S2: "tenemos que tener alguna forma de registar algunos snippet que podamos incluir" — snippets shipped as `snippets/swift.json` (VSCode format) + `package.json` contributes, loadable by any engine (verified: mini.snippets from_lang; documented: LuaSnip from_vscode). Adding a snippet = adding a JSON entry. (Format proposed by assistant; user did not object.)
- S3: "generalizar la api de status bar para que de los datos que necesito y asi que todo el mundo pueda hacer su configuracion como quiera" — one function returns plain data (no formatting, no icons, no lualine coupling).
- S4: "el target que esta seleccionado para que cuando se le resgistre un bind se pueda hacer build y run o clear, el nombro del proyecto, tipo etc todos esos datos que sean utiles" — status data includes selected target, project name/type/root; build and run act on the selected target; clean available.
- S5: "los errores la cantidad total" — status exposes error/warning counts from both LSP diagnostics (open buffers) and the last build output (whole project). (Two counts proposed by assistant after explaining LSP only covers open buffers.)
- S6: "cuando subamos los cambios para a hacer realsea con un tag asi que no creo que haya problema." — breaking removal is approved: delete `statusline_simple`, `statusline_detailed`, `get_lualine_parts`, `get_statusline_info` and LuaSnip code without deprecation shims.
- S7 (found during session): LSP `root_dir` uses the old lspconfig `(fname)` signature and crashes under `vim.lsp.config`, which calls `root_dir(bufnr, on_dir)`: "path: expected string, got number".
- S8: "Si jobstart falla al arrancar, el estado queda en running para siempre."
- S9: "find_root usa vim.fs.root, que existe recién en Neovim 0.10, pero el plugin dice soportar 0.8."
- S10: "Dos comandos al mismo tiempo (por ejemplo un build mientras corre un run) se pisan el estado."
- S11: "Si algún autocmd de SwiftStatusChanged tira un error, aborta el comando que lo disparó."
- S12: "Un target elegido en otro proyecto puede romper el build del proyecto actual."
- S13: "el swift lint me mostro dos errores ahora despues que guarde antes mientras editaba y cambiaba de modos no" + "si agrégalo" — lint the unsaved buffer asynchronously while editing (`lint_on_change`, debounced, `--use-stdin`); lint on save becomes async.
- S14 (user "si" to): "Si SwiftLint falla (se cae o sale con error), los diagnósticos de lint se borran sin avisarte." and "Al leer por stdin, SwiftLint no conoce la ruta del archivo, así que ignora las exclusiones de .swiftlint.yml y analiza archivos que excluiste."
- S15: "entro al path de contador y le doy vi abre y se queda dicendo swift package detected y se demora un mundo" — the first get_targets must not block on dump-package.
- S16: "revisa que pasa cuando abres nvim en un repo como el de swift.nvim" + "se queda frizado" + "si, sigue y corrígelo" — opening a tv picker must not freeze Neovim.

## Tasks

- [x] T1 (S1, S2) snippets → `snippets/swift.json` + `package.json`; rewrite `features/snippets.lua` without LuaSnip; health, docs, examples. Route: inline. Commit f4ed546.
- [x] T2 (S7) root_dir with `(bufnr, on_dir)` for vim.lsp.config, `(fname)` for lspconfig fallback; test. Route: inline. Commit d07f53f.
- [x] T3 (S4, S5) build runner: build/run use selected target, clean; track build state + error/warning counts; emit `User SwiftStatusChanged`. Route: inline. Commit 9ef3a9f.
- [x] T4 (S3, S4, S5, S6) `require("swift").status()` data API; remove old statusline helpers; update examples/docs. Route: inline. Commit c813ce8.

Route evidence: units share docs (README, DOCUMENTATION.md, doc/swift.txt), so writes stay inline and sequential.
- [x] T5 (S3) status() must not block statusline redraws: stale-while-revalidate for SPM targets. Route: inline. Commit 18139f2. Risk: item 4 (async ordering).
- [x] T6 (S8-S12) review follow-ups: jobstart failure, 0.8-safe find_root, command generations, pcall'd event, per-project target validation. Route: inline. Commit 3d7c88c. Risk: item 4 (command generations).
- [x] T7 (S13) async SwiftLint on change and on save. Route: inline. Commit b07a486. Risk: item 4 (async job ordering).
- [x] T8 (S14) linter failure handling + .swiftlint.yml exclusions (--force-exclude probe). Route: inline. Commit acd62e5. Risk: item 4 (async probe/lint chaining).
- [x] T9 (S15) non-blocking first get_targets. Route: inline. Commit: see L23.
- [x] T10 (S16) endless upward walk from term:// buffers. Route: inline. Commit: see L24.

## Log

- L1 (user, 2026-12-04, verbatim): "quiero actualizarlo con algunos cambios fuertes" / "primero quiero quitar luasnippet y generalizar la api de status bar para que de los datos que necesito y asi que todo el mundo pueda hacer su configuracion como quiera. entonces tenemos que tener alguna forma de registar algunos snippet que podamos incluir"
- L2 (user, verbatim): "el target que esta seleccionado para que cuando se le resgistre un bind se pueda hacer build y run o clear, el nombro del proyecto, tipo etc todos esos datos que sean utiles, los errores la cantidad total"
- L3 (user, verbatim): "si no tienes errores del lsp no creo que tengas errores en el build" → assistant noted vim.diagnostic only covers loaded buffers; proposed both counts.
- L4 (user, verbatim): "cuando subamos los cambios para a hacer realsea con un tag asi que no creo que haya problema."
- L5: baseline suite green on c45305e (2 spec files, 3 tests). Found build/run ignore the selected target.
- L6: T1 done f4ed546. RED 4/4 fail → GREEN; suite green; stylua 2.6.0 clean; luacheck unavailable locally (CI covers). mini.snippets from_lang loads 50 from repo only. Count is 50, not 51 (51 included a comment line). Assess: medium, review_due false (under_budget); reviewed boundary stays c45305e. Engram mirror pending: server rejects project "swift.nvim" (unknown_project).
- L7: CHANGELOG v0.1.0 claims target_manager/build_runner specs, but de3b690 only lives on origin/feature/improvements-v0.1 and origin/sweep/0.11-apis, not main. Report to user; out of scope.
- L8: T2 d07f53f. RED reproduced "path: expected string, got number" (3/4 fail) → GREEN. E2E: real sourcekit attaches with root = Package.swift dir.
- L9: T3 9ef3a9f. build uses --target only when explicitly selected (keeps whole-package default for :SwiftBuild); run uses `swift run <name>` for executable current target. Real-package E2E found two bugs fixed under RED/GREEN: job chunks split lines (collect_output), SwiftPM "error: Build failed" summary counted. Local `swift build` cannot compile on this machine: "error: Could not parse output of `/usr/sbin/ld -version_details` as JSON: GNU ld (Gentoo 2.47 p1)" — environment issue, compile-error counting covered by unit tests only.
- L10: T4 c813ce8. swift.status module + require("swift").status(); set_current_target fires the event; old helpers removed; examples/statusline.lua replaces lualine-integration.lua; :h swift-status. Verified against a real SPM package (dump-package targets, count 2).
- L11: Close. Suite 6 spec files green; stylua 2.6.0 clean; helptags OK; luacheck not run locally. Assess c45305e..c813ce8: medium, under_budget, no review due; boundary pending at c45305e. Not pushed; release tag is the user's decision. Engram mirror still pending (unknown_project).
- L12 (user, verbatim): "ahora quiero probar un status line custom solo cuando swift detecta que es un proyecto en swift" → user chose a Swift section inside their existing mini.statusline (user config, not this repo). Found dump-package (200-600 ms) ran synchronously on statusline redraw every 60 s → T5.
- L13: T5 18139f2, RED 2/2 → GREEN, also green with swift absent from PATH (manifest fallback). Native review c45305e..18139f2: consent granted, lenses resilience/readability/reliability, approved, acknowledged (lineage review-4f2440026abc0fb3, authority burned). Reviewed boundary advances to 18139f2.
- L14: Advisory (non-blocking) findings to consider as follow-up: R3-state-stuck-running-on-jobstart-failure, R3-find-root-requires-vim-fs-root (vim.fs.root needs 0.10; plugin claims 0.8), R3/R4-overlapping-commands-clobber-state, R4-listener-error-aborts-command, R3-stale-global-selection-breaks-build, R2-find-root-cwd-fallback, R2-cache-timeout-literal (config cache_timeout ignored), R2-run-target-duplicated, R2-state-shape-duplicated, R2-orphaned-get-targets-comment, R3-snippet-cache-shared-mutable.
- L15 (user, verbatim): "vamos a arreglar todo eso" (the five follow-ups S8-S12).
- L16: T6 3d7c88c. RED: 4 failing (S8, S9, S10, S12) → GREEN; suite 7 spec files green; stylua clean. S11 not reproducible on Neovim 0.12.6: nvim_exec_autocmds reports a listener error without propagating it (pcall ok=true); pcall added defensively for older versions, no RED.
- L17: Native review 18139f2..38c9e3d: consent granted, lenses resilience/reliability, approved, acknowledged (lineage review-84d2946603a03fd2). Advisory follow-ups: R3-jobstart-error-path-bypasses-failure-branch (jobstart can raise, e.g. invalid cwd, instead of returning <=0), R3-find-upward-relative-path, R3/R4 selection validation drops the selection when targets cannot be listed, R3-listener-pcall-unproved. Also found: lsp.restart() runs `LspRestart sourcekit`, which does not exist on Neovim 0.12 (use `:lsp restart`).
- L18 (user, verbatim): "el swift lint me mostro dos errores ahora despues que guarde antes mientras editaba y cambiaba de modos no" → linter only ran on BufWritePost, synchronously (vim.system():wait(), 5 s timeout). User: "si agrégalo".
- L19: T7 b07a486. RED 4/5 → GREEN; extra RED found while implementing: a killed run's callback published an empty result and cleared the in-flight marker (race test fails on the old guard, passes 3/3 with the per-run token). E2E with real swiftlint 0.65.1: 3 issues on an unsaved buffer that was never written to disk. Suite 8 spec files green; stylua clean.
- L20: Native review a645b6c..4056058 (lineage review-a9ed7c71c90cccd9): consent granted; reliability opened correction R3-save-lint-notification-silently-removed (dropping the on-save summary was unrequested). Correction 3f21db9 under RED/GREEN restores the summary on save (declared 30 lines, actual 82 incl. test and moved code; budget 147). Targeted validation approved, acknowledged. Advisory follow-ups: R3/R4 swiftlint failure (non-zero exit, crash) silently clears diagnostics; R4 stdin lint ignores .swiftlint.yml path exclusions (needs --path); R3 on-save/auto-fix path untested.
- L21 (user, verbatim): "si". Verified with swiftlint 0.65.1: stdin mode ignores paths, no --path option ("Error: Unknown option '--path'"); --force-exclude on disk honors `excluded` ("No lintable files found", exit 1); exit 2 = error violations; bad flag exit 64. Pre-existing: on-disk lint never passed --force-exclude, so exclusions were ignored before this branch too.
- L22: T8 acd62e5. RED 3/4 on previous linter (4th pins existing behavior). Extra REDs found: SIGABRT from unreadable --config reported by vim.system as code 0 + signal 6 (was cleared as clean); exclusion cache not refreshed after saving .swiftlint.yml. E2E real swiftlint: excluded Gen/a.swift 0 diag, Src/b.swift 1 diag, broken config keeps 1 diag + "SwiftLint failed: Could not read configuration...". Suite 8 files green, linter 13/13; stylua clean.
- L23 (user, verbatim): "ahora mismo tiene bugs entro al path de contador y le doy vi abre y se queda dicendo swift package detected y se demora un mundo luego le doy f y se demora otro mundo para cargar la lista de archivos". Cause: sync dump-package on empty cache while a build and two sourcekit-lsp index builds held .build. T9 2a1c06d: RED blocked 3041 ms with a hanging swift on PATH; GREEN. Real nvim in contador with index build running: startup 467 ms, get_targets 6 ms. `f` = :Tv files lists 7 files (fd honors .gitignore); its delay was CPU contention. Suite 8 files green; stylua also reformatted linter_spec.lua.
- L24 (user, verbatim): "se queda frizado" / "si, sigue y corrígelo". Repro in real UI (tmux): any :Tv channel froze nvim (no RPC reply, ~60-98% CPU). Bisect: laststatus=3 + statusline section_swift -> status() -> get_buffer_dir() returned "term://..." -> find_file_upwards loops at ".". T10 451608d: RED 4/5 (step-limited), GREEN; suite 9 spec files green. Real UI after fix: f/g in swift.nvim and f in contador open tv, nvim responsive.
