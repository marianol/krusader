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

`build.sh` passes `-I platforms/<name>` to ca65, so the `.include "platform.inc"` and `.include "rom.asm"` lines in `krusader.asm` pick up the chosen platform's files. 

## Adding a platform

Create `platforms/<name>/` with three files.

**`platform.inc`** must define:

| Symbol | Meaning |
|---|---|
| `CODE_PAGE`, `SRC_PAGE`, `TABLE_PAGE` | High bytes of the assembled code area, the source storage, and the symbol table boundary. |
| `WOZMON_IN_ROM` | 1 if a WozMon with the standard entry points is in ROM at $FF00-$FFFF. Krusader then uses `PRBYTE` ($FFDC) as `OUTHEX` and `PRHEX` ($FFE5) and leaves out its own copies. 0 if not: Krusader builds `OUTHEX` and `PRHEX` on top of `OUTCH`. |
| `OUTCH` | Address of the routine that prints the character in A. Must preserve A, X and Y. |
| `GETKEY` | Address of the non-blocking key read (a label in `rom.asm`, or an address in `platform.inc`). Returns C=1 and the character in A if a key was pressed, C=0 (A undefined) if not. Must preserve X and Y. |
| `SEND_LF` | 1 if a new line sends CR and LF, 0 for CR only. |
| `MONTOR`, `GETLINE` | Monitor entry, and a routine that reads and runs one monitor line and then returns. Used by the shell `$` and `!` commands and by the mini-monitor. Always required, even with `MINIMONITOR` off, because both commands are in the shell's command table. |

Krusader builds its blocking `GETCH` on top of `GETKEY`, and drops any line feed (`$0A`) it receives. The `LIST` and `D` commands call `GETKEY` once per line, so a key press stops them.

**What the platform must do**
- **Hardware initialisation.** Krusader never touches the hardware setup. A UART, PIA or any other device must be initialised before `MAIN` runs, by the platform's reset code.
- **Start and vectors.** Reset must end up at `MAIN` (or in a monitor from which `MAIN` is started). The IRQ/BRK vector must point at `DEBUG`, so keep device interrupts disabled: any interrupt enters the mini-monitor as if it were a `BRK`.
- **Lowercase.** The input routines only accept upper case letters, so `GETKEY` must convert lowercase to uppercase.
- **Backspace.** Krusader treats only `$08` (BS) as backspace. Terminals that send DEL (`$7F`) should be mapped to `$08` by `GETKEY`, or by the terminal settings. It is not done in Krusader to save code.
- **End of line.** Enter must come in as `$0D` (CR).

**`rom.asm`** is included at the end of `krusader.asm`. It holds whatever code the platform needs in the image (for example the monitor, a display driver, hardware initialisation, and the interrupt vectors, which must point `IRQ/BRK` at `DEBUG`). Put it in segments that `krusader.cfg` places at fixed addresses.

**`krusader.cfg`** is the ld65 configuration: where the ROM sits and its size, and the addresses of any fixed segments.

The ROM build only: the RAM build (`INROM=0`) of the original is not supported here.

## Status

The Apple 1 / Replica 1 platform is split out and builds. Another platform has not been built on real hardware, and the generic path (no WozMon, `SEND_LF`) has only been assembled, not run.

The Apple 1 image is no longer byte-identical to the original ROM, because the keyboard is now read through the `GETKEY` routine. It was checked by running both images in an emulator with the same typed session (new program, list, assemble, run, disassemble); the output is identical.

Formatting: labels in column 0 and ending in a colon, instructions in column 8, operands in column 12, trailing comments in column 32, spaces instead of tabs, lowercase directives. Comment text is unchanged.
