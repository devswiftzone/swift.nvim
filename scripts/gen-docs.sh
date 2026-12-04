#!/usr/bin/env bash
# Generate the in-editor help (doc/swift.nvim.txt) and the man page
# (man/swift.nvim.7) from the docs/ wiki, so docs/ stays the single source.
#
#   scripts/gen-docs.sh                # regenerate both
#   scripts/gen-docs.sh --check        # fail if the generated files are stale
#   scripts/gen-docs.sh --install-man  # also copy the man page to ~/.local/share/man
#
# Needs pandoc >= 3.0. panvimdoc is fetched once (pinned) into $PANVIMDOC_DIR.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
PANVIMDOC_REPO=https://github.com/kdheepak/panvimdoc
PANVIMDOC_REV=${PANVIMDOC_REV:-017d3ac2000127fa1d2c61413e0107287624c6bd}
PANVIMDOC_DIR=${PANVIMDOC_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/swift.nvim/panvimdoc}

# Reading order of the wiki; docs/README.md is GitHub navigation only.
PAGES=(
  installation.md
  getting-started.md
  configuration.md
  commands.md
  keymaps.md
  features/lsp.md
  features/build-and-run.md
  features/formatting.md
  features/linting.md
  features/debugging.md
  features/xcode.md
  features/snippets.md
  features/statusline.md
  troubleshooting.md
)

mode=generate
install_man=false
for arg in "$@"; do
  case "$arg" in
    --check) mode=check ;;
    --install-man) install_man=true ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

command -v pandoc >/dev/null || { echo "pandoc not found (https://pandoc.org/installing.html)" >&2; exit 1; }

if [ ! -d "$PANVIMDOC_DIR/.git" ]; then
  git clone --quiet "$PANVIMDOC_REPO" "$PANVIMDOC_DIR"
fi
git -C "$PANVIMDOC_DIR" -c advice.detachedHead=false checkout --quiet "$PANVIMDOC_REV" 2>/dev/null ||
  { git -C "$PANVIMDOC_DIR" fetch --quiet origin && git -C "$PANVIMDOC_DIR" -c advice.detachedHead=false checkout --quiet "$PANVIMDOC_REV"; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One markdown file in reading order, without the GitHub-only blocks.
combined="$work/swift.nvim.md"
for page in "${PAGES[@]}"; do
  [ -f "$ROOT/docs/$page" ] || { echo "missing docs/$page" >&2; exit 1; }
  awk '/<!-- panvimdoc-ignore-start -->/{skip=1; next} /<!-- panvimdoc-ignore-end -->/{skip=0; next} !skip' \
    "$ROOT/docs/$page"
  printf '\n'
done > "$combined"

mkdir -p "$work/doc" "$work/man"

# vimdoc: command definition lists become *:SwiftXxx* tags (--doc-mapping)
(
  cd "$work"
  "$PANVIMDOC_DIR/panvimdoc.sh" \
    --project-name swift.nvim \
    --input-file "$combined" \
    --vim-version "Neovim >= 0.10" \
    --toc true \
    --description "Swift development for Neovim" \
    --dedup-subheadings true \
    --demojify true \
    --treesitter true \
    --doc-mapping true \
    --doc-mapping-project-name false \
    --no-date true \
    --shift-heading-level-by 0 >/dev/null
)

# man page: section 7 (miscellaneous), NAME first as man(7) expects
{
  printf '# NAME\n\nswift.nvim - Swift development for Neovim\n\n'
  cat "$combined"
  printf '\n# SEE ALSO\n\n`:help swift.nvim` inside Neovim, https://github.com/devswiftzone/swift.nvim\n'
} > "$work/man.md"
pandoc "$work/man.md" --standalone --from gfm --to man \
  --metadata title=SWIFT.NVIM --metadata section=7 \
  --metadata header="swift.nvim manual" --metadata footer=swift.nvim \
  --output "$work/man/swift.nvim.7"
# Left-align, and keep groff quiet about table cells whose code or paths
# cannot be broken ("cannot adjust line"); mandoc (macOS) skips the .if.
# (awk, not `sed -i`: BSD sed on macOS has a different -i and `a` syntax)
awk '{ print } /^\.TH / { print ".ad l"; print ".if \\n(.g .warn 0" }' \
  "$work/man/swift.nvim.7" > "$work/man/swift.nvim.7.tmp"
mv "$work/man/swift.nvim.7.tmp" "$work/man/swift.nvim.7"

if [ "$mode" = check ]; then
  stale=0
  for f in doc/swift.nvim.txt man/swift.nvim.7; do
    if ! cmp -s "$work/$f" "$ROOT/$f"; then
      echo "stale: $f (run scripts/gen-docs.sh)" >&2
      stale=1
    fi
  done
  exit $stale
fi

mkdir -p "$ROOT/doc" "$ROOT/man"
cp "$work/doc/swift.nvim.txt" "$ROOT/doc/swift.nvim.txt"
cp "$work/man/swift.nvim.7" "$ROOT/man/swift.nvim.7"
echo "generated doc/swift.nvim.txt and man/swift.nvim.7"

if $install_man; then
  dest=${XDG_DATA_HOME:-$HOME/.local/share}/man/man7
  mkdir -p "$dest"
  cp "$ROOT/man/swift.nvim.7" "$dest/"
  echo "installed $dest/swift.nvim.7 (man swift.nvim)"
fi
