# Krusader portable (work in progress)

*by [Mariano Luna](https://github.com/marianol)*

A reformatted and restructured copy of `Krusader 1.3 65C02.asm`, being made easier to port to other 6502 SBCs. The original files in the repository root are not changed by this work.

## Layout

    portable/
    ├── build.sh                    ./build.sh [platform]  (default: apple1)
    ├── src/                        platform independent code
    │   ├── krusader.asm            main source
    │   ├── defines.asm             constants, build switches, WozMon addresses, key macros
    │   └── zeropage.asm            zero page map
    ├── platforms/<name>/           everything specific to one board
    │   ├── platform.inc            memory layout, I/O addresses and switches (definitions only)
    │   ├── rom.asm                 platform code: monitor, display driver, vectors
    │   └── krusader.cfg            ld65 memory layout (ROM address and size, fixed segments)
    └── out/<platform>/             build output (only the .bin is tracked)

## Building

Requires `ca65` and `ld65` on the PATH.

    cd portable
    ./build.sh            # platforms/apple1 -> out/apple1/krusader.bin
    ./build.sh <name>     # any folder under platforms/

`build.sh` passes `-I platforms/<name>` to ca65, so the `.include "platform.inc"` and `.include "rom.asm"` lines in `krusader.asm` pick up the chosen platform's files. The Apple 1 build is byte-identical to the Krusader half (last 4 KB) of `ROM/65C02.rom.bin`.

## Adding a platform

Create `platforms/<name>/` with three files.

**`platform.inc`** must define:

| Symbol | Meaning |
|---|---|
| `CODE_PAGE`, `SRC_PAGE`, `TABLE_PAGE` | High bytes of the assembled code area, the source storage, and the symbol table boundary. |
| `WOZMON_IN_ROM` | 1 if a WozMon with the standard entry points is in ROM at $FF00-$FFFF. Krusader then uses `PRBYTE` ($FFDC) as `OUTHEX` and `PRHEX` ($FFE5) and leaves out its own copies. 0 if not: Krusader builds `OUTHEX` and `PRHEX` on top of `OUTCH`. |
| `OUTCH` | Address of the routine that prints the character in A. |
| `KBD`, `KBDRDY` | Keyboard data and status registers. They may be the same address. |
| `KBD_READY_NEG` | 1 if a key is ready when `KBDRDY` bit 7 is set, 0 if when it is nonzero. |
| `INMASK` | Mask applied to the character read ($FF for none). |
| `SEND_LF` | 1 if a new line sends CR and LF, 0 for CR only. |
| `MONTOR`, `GETLINE` | Monitor entry, and a routine that reads and runs one monitor line and then returns. Used by the mini-monitor `$` and `!` commands (`MINIMONITOR` in `defines.asm`). |

**`rom.asm`** is included at the end of `krusader.asm`. It holds whatever code the platform needs in the image (for example the monitor, a display driver, hardware initialisation, and the interrupt vectors, which must point `IRQ/BRK` at `DEBUG`). Put it in segments that `krusader.cfg` places at fixed addresses.

**`krusader.cfg`** is the ld65 configuration: where the ROM sits and its size, and the addresses of any fixed segments.

The ROM build only: the RAM build (`INROM=0`) of the original is not supported here.

## Status

The Apple 1 / Replica 1 platform is split out and builds. Another platform has not been built on real hardware, and the generic path (no WozMon, `SEND_LF`, shared `KBD`/`KBDRDY`) has only been assembled, not run.

Formatting: labels in column 0 and ending in a colon, instructions in column 8, operands in column 12, trailing comments in column 32, spaces instead of tabs, lowercase directives. Comment text is unchanged.
