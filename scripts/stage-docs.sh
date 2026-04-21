#!/usr/bin/env bash
# Stage repo markdown into docs_build/ for MkDocs to render.
# We do it this way so the markdown files at the repo root (README.md etc.)
# still render natively on GitHub, while MkDocs gets a clean structure.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
STAGE="$ROOT/docs_build"

rm -rf "$STAGE"
mkdir -p "$STAGE"

# Copy markdown into stage, preserving paths, excluding build/vendor dirs
cd "$ROOT"
find . \
  \( -path ./docs_build -o -path ./site -o -path ./.git -o -path ./node_modules \) -prune -o \
  -type f -name "*.md" -print | while read -r f; do
    # Strip leading ./
    rel="${f#./}"
    dest="$STAGE/$rel"
    mkdir -p "$(dirname "$dest")"
    cp "$f" "$dest"
done

# The top-level README becomes the site's index page.
cp "$ROOT/README.md" "$STAGE/index.md"

echo "Staged $(find "$STAGE" -name '*.md' | wc -l) markdown files into $STAGE"
