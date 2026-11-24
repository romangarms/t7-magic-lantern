#!/usr/bin/env bash
# Check out upstream Magic Lantern at the pinned commit and apply this port on top.
#   ML_DIR  where the upstream tree goes (default: ml/work/magiclantern_simplified)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/UPSTREAM"
ML_DIR="${ML_DIR:-$HERE/work/magiclantern_simplified}"

if [ ! -d "$ML_DIR/.git" ]; then
    mkdir -p "$ML_DIR"
    git -C "$ML_DIR" init -q
    git -C "$ML_DIR" remote add origin "$UPSTREAM_URL"
fi
if ! git -C "$ML_DIR" cat-file -e "$UPSTREAM_COMMIT^{commit}" 2>/dev/null; then
    echo "Fetching upstream $UPSTREAM_COMMIT ..."
    git -C "$ML_DIR" fetch -q --depth 1 origin "$UPSTREAM_COMMIT"
fi

# reset to pristine upstream, then apply our patches
git -C "$ML_DIR" checkout -q -f "$UPSTREAM_COMMIT"
git -C "$ML_DIR" clean -q -fdx
for p in "$HERE"/patches/*.patch; do
    echo "Applying $(basename "$p")"
    git -C "$ML_DIR" apply "$p"
done
cp -r "$HERE/platform/2000D.130" "$ML_DIR/platform/"
echo "Prepared: $ML_DIR"
