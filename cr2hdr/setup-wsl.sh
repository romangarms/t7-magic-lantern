#!/usr/bin/env bash
# One-time install of cr2hdr into ~/cr2hdr (WSL Ubuntu, or any Debian/Ubuntu).
#   bash cr2hdr/setup-wsl.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/cr2hdr"

echo "== installing packages (asks for your Linux password) =="
sudo apt-get update -q
sudo apt-get install -y build-essential git python3-venv libimage-exiftool-perl

mkdir -p "$DEST/bin"
echo "== python environment for the dcraw stand-in (rawpy/LibRaw) =="
[ -d "$DEST/venv" ] || python3 -m venv "$DEST/venv"
"$DEST/venv/bin/pip" install -q --upgrade pip
"$DEST/venv/bin/pip" install -q rawpy numpy docutils

echo "== fetching Magic Lantern sources and building cr2hdr =="
# build in the Linux filesystem; much faster than /mnt/c
export ML_DIR="$DEST/ml-src"
export PATH="$DEST/venv/bin:$PATH"     # rst2html for module_strings.h
"$HERE/build.sh" "$DEST/cr2hdr"

cp "$HERE/cr2hdr.sh" "$DEST/cr2hdr.sh"
cp "$HERE/bin/dcraw" "$DEST/bin/dcraw"
chmod +x "$DEST/cr2hdr.sh" "$DEST/bin/dcraw" "$DEST/cr2hdr"
rm -rf "$DEST/cr2hdr-src"   # layout from the first, pre-repo version

mkdir -p "$HOME/.local/bin"
ln -sf "$DEST/cr2hdr.sh" "$HOME/.local/bin/cr2hdr"
echo
echo "Done. In Windows, drag CR2 files onto cr2hdr\\cr2hdr.bat"
echo "In WSL:  cr2hdr /mnt/c/path/to/IMG_0001.CR2"
