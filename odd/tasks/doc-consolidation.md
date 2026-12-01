# doc-consolidation

Consolidate swift.nvim documentation per the approved improvement #4: README as hub, native vimhelp, remove redundant docs.

## Specs

- S1 (user-approved proposal, quoted verbatim): "**4. Documentación consolidada** 🟢 (opcional) ... README como hub + `doc/` de vimhelp que es lo nativo de plugins Neovim, y eliminar las redundantes."
- S2: "(Documentación ... son 8 docs que se superponen y se van a desincronizar ... no de drift). Sugiero..."

## Target structure

- `README.md`: hub (~<350 lines): badges, short feature list, TOC pointing to DOCUMENTATION.md, Quick Start condensed, links. Absorb unique content from GETTING_STARTED.md and INSTALL.md (prerequisites, per-plugin-manager install).
- `doc/swift.txt`: native vimhelp reference (:h swift): commands (SwiftXxx), setup options table, default mappings, healthcheck notes. ~Condensed reference, not a transcription of DOCUMENTATION.md. Include MODEL: help tags +中外 formatting.
- `DOCUMENTATION.md`: stays as the deep reference; fix inbound links.
- Keep: SNIPPETS.md (independent value), CONTRIBUTING.md, SECURITY.md, CODE_OF_CONDUCT.md, SUPPORT.md (community standards).
- DELETE: GETTING_STARTED.md, INSTALL.md, FEATURES_SUMMARY.md, FEATURES_ROADMAP.md, DEPENDENCIES.md (all superseded; DEPENDENCIES unique install bits move to README/DOCUMENTATION).

## Tasks

- T1 (S1) doc/swift.txt vimhelp reference (worker U1, surface: doc/swift.txt).
- T2 (S1) README hub rewrite + delete redundant docs + update all inbound markdown links (worker U2, surface: README.md + deletions + link fixes in remaining docs).

## Log

- L1 (user, verbatim): "ahora el 4" — approving improvement #4 of the session list.
- L2: Inventario: DOCUMENTATION 1690l, README 1202l, DEPENDENCIES 563l, SNIPPETS 362l, FEATURES_ROADMAP 331l, FEATURES_SUMMARY 308l, INSTALL 187l, SUPPORT 140l, GETTING_STARTED 123l; community standards kept.

- L3: T1 committed 198a15a (doc/swift.txt, verified: 40 command tags match grep of source, 78-col, modeline).
- L4: T2 committed bc5deff (README 1202→351 hub; 5 redundant docs deleted; link fixes in CONTRIBUTING/SUPPORT). Parent inline-applied option 3: PR template one-line fix (W:4qy1w2 committed as chore(ci)).
- L5: README diff is large-deletion but deliberate (consolidation); feature doc records the slice boundary.
