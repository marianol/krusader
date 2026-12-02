#!/bin/sh
# Build Krusader with the cc65 toolchain (ca65/ld65).
# Usage: ./build.sh [65c02|6502|65c02p]   (default: 65c02)
set -e
mkdir -p out
case "${1:-65c02}" in
  65c02) SRC="Krusader 1.3 65C02.asm"; OUT=krusader-65c02 ;;
  65c02p) SRC="Krusader 1.3P 65C02.asm"; OUT=krusader-65c02p ;;
  6502)  SRC="krusader 1.3.asm";       OUT=krusader-6502 ;;
  *) echo "usage: $0 [65c02|6502|65c02p]" >&2; exit 1 ;;
esac
ca65 "$SRC" -o "out/$OUT.o" -l "out/$OUT.lst"
ld65 -C krusader.cfg "out/$OUT.o" -o "out/$OUT.bin" -m "out/$OUT.map"
