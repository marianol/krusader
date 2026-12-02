#!/bin/sh
# Build the 65C02 version with the cc65 toolchain (ca65/ld65)
set -e
ca65 "Krusader 1.3 65C02.asm" -o krusader.o -l krusader.lst
ld65 -C krusader.cfg krusader.o -o krusader.bin -m krusader.map
