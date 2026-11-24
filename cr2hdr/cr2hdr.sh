#!/bin/sh
# Run cr2hdr with the LibRaw-backed dcraw stand-in (and its Python venv) on PATH.
# Usage: cr2hdr.sh FILE.CR2 [more files...]   -> writes FILE.DNG next to each input
HERE="$(cd "$(dirname "$0")" && pwd)"
PATH="$HERE/bin:$HERE/venv/bin:$PATH" exec "$HERE/cr2hdr" "$@"
