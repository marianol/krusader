#!/bin/sh
# Build the portable Krusader with the cc65 toolchain (ca65/ld65).
# Usage: ./build.sh [platform]   (default: apple1)
# Platforms are the folders under platforms/. Output goes to out/<platform>/.
set -e
cd "$(dirname "$0")"
PLATFORM="${1:-apple1}"
CFG="platforms/$PLATFORM/krusader.cfg"
[ -f "$CFG" ] || { echo "unknown platform '$PLATFORM'. Available: $(ls platforms | tr '\n' ' ')" >&2; exit 1; }
OUT="out/$PLATFORM"
mkdir -p "$OUT"
INC="-I platforms/$PLATFORM"
[ -d "platforms/$PLATFORM/include" ] && INC="$INC -I platforms/$PLATFORM/include"
ca65 $INC src/krusader.asm -o "$OUT/krusader.o" -l "$OUT/krusader.lst"
ld65 -C "$CFG" "$OUT/krusader.o" -o "$OUT/krusader.bin" -m "$OUT/krusader.map"
