#!/usr/bin/env bash
# Build the camera files (autoexec.bin, symbols, dual_iso module) and lay out a card.
# Output: build/card/  -> copy its contents to the top level of a bootable SD card.
# Needs: arm-none-eabi-gcc, make, python3, docutils (rst2html), git.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ML_DIR="${ML_DIR:-$HERE/work/magiclantern_simplified}"
OUT="${OUT:-$HERE/../build/card}"
export ML_DIR

"$HERE/prepare.sh"

echo "== building autoexec.bin =="
make -C "$ML_DIR/platform/2000D.130" -j"$(nproc)"
echo "== building dual_iso module =="
make -C "$ML_DIR/modules/dual_iso"

echo "== assembling card in $OUT =="
rm -rf "$OUT"
mkdir -p "$OUT/ML/"{fonts,cropmks,data,modules,LOGS}
B="$ML_DIR/platform/2000D.130/build"
cp "$B/autoexec.bin" "$OUT/"
cp "$B/t7_130.sym" "$OUT/ML/modules/"
cp "$ML_DIR/modules/dual_iso/build/dual_iso.mo" "$OUT/ML/modules/"
cp "$ML_DIR"/data/fonts/*.rbf "$OUT/ML/fonts/"
cp "$ML_DIR"/data/cropmks/*.bmp "$OUT/ML/cropmks/"
cp "$ML_DIR"/data/vram/{apsc8p,apsc8r,ff8p,ff8r}.lut "$OUT/ML/data/"
(cd "$OUT" && find . -type f | sort | xargs md5sum)
echo "Done. Copy everything in $OUT to the card."
