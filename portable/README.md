# Krusader portable (work in progress)

*by [Mariano Luna](https://github.com/marianol)*

A reformatted and restructured copy of `Krusader 1.3 65C02.asm` ((c) 2009 Ken Wessen), being made easier to port to other 6502 SBCs. The original files in the repository root are not changed by this work.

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
    └── out/<platform>/             build output (the .bin, .o and .map are tracked)

`platforms/apple1` is the original Replica 1 build. `platforms/simple6502` is for the [simple6502](https://github.com/marianol/simple6502) SBC, built into its ROM (it needs a BIOS update, see its README). `platforms/template` is a generic example and a starting point for a new board.

## Building

Requires `ca65` and `ld65` on the PATH.

    cd portable
    ./build.sh            # platforms/apple1 -> out/apple1/krusader.bin
    ./build.sh <name>     # any folder under platforms/

`build.sh` passes `-I platforms/<name>` to ca65, so the `.include "platform.inc"` and `.include "rom.asm"` lines in `krusader.asm` pick up the chosen platform's files. 

## Adding a platform

Copy `platforms/template/` to `platforms/<name>/` and edit it. Its [README](platforms/template/README.md) walks through each file. In short, create `platforms/<name>/` with three files.

**`platform.inc`** must define:

| Symbol | Meaning |
|---|---|
| `CODE_PAGE`, `SRC_PAGE`, `TABLE_PAGE` | High bytes of the assembled code area, the source storage, and the symbol table boundary. |
| `WOZMON_IN_ROM` | 1 if a WozMon is in ROM. Krusader then uses its `PRBYTE` as `OUTHEX` and its `PRHEX`, and leaves out its own copies. They are at the standard Apple 1 addresses ($FFDC and $FFE5) unless the platform sets `W_PRBYTE` and `W_PRHEX` to the real addresses (any routines with the same job will do, for example BIOS routines). 0 if there is no WozMon: Krusader builds `OUTHEX` and `PRHEX` on top of `OUTCH`. |
| `OUTCH` | Address of the routine that prints the character in A. Must preserve A, X and Y. |
| `GETKEY` | Address of the non-blocking key read (a label in `rom.asm`, or an address in `platform.inc`). Returns C=1 and the character in A if a key was pressed, C=0 (A undefined) if not. Must preserve X and Y. |
| `KRUSADER_SEGMENT` | `.define KRUSADER_SEGMENT "CODE"`: the segment that holds Krusader and `rom.asm`. Use another name if it is linked with programs that also use `CODE` (see the simple6502 platform). `krusader.cfg` must place it. |
| `PLATFORM_ZEROPAGE` | Optional. Define it (`PLATFORM_ZEROPAGE = 1`) and provide `zeropage.inc`, and that map is used instead of `src/zeropage.asm`. Needed if the board's own zero page use collides with Krusader's. Copy `src/zeropage.asm` and move what has to move (IOBUF must stay at $00, and the blocks marked contiguous must stay together). |
| `SEND_LF` | 1 if a new line sends CR and LF, 0 for CR only. |
| `MONTOR`, `GETLINE` | Monitor entry, and a routine that reads and runs one monitor line and then returns. Used by the shell `$` and `!` commands and by the mini-monitor. Always required, even with `MINIMONITOR` off, because both commands are in the shell's command table. |

Krusader builds its blocking `GETCH` on top of `GETKEY`, and drops any line feed (`$0A`) it receives. The `LIST` and `D` commands call `GETKEY` once per line, so a key press stops them.

**What the platform must do**
- **Hardware initialisation.** Krusader never touches the hardware setup. A UART, PIA or any other device must be initialised before `MAIN` runs, by the platform's own code.
- **Starting Krusader.** Krusader's entry point is the label `MAIN`, at the start of the ROM image. The platform can point its RESET vector at `MAIN`, or leave RESET in a monitor or command interpreter and start Krusader from there, for example with `JMP $F000`, or `F000R` in WozMon as on the Apple 1. The only requirement is that the hardware is initialised first.
- **IRQ/BRK.** Krusader's mini-monitor (`DEBUG`) is entered by a `BRK`. The platform is not forced to point its IRQ/BRK vector at it: Krusader keeps a flag in zero page, `RUNFLAG` ($F7), that is nonzero while a program started from Krusader is running (with the shell `R` command or the mini-monitor `R`). The shell clears it on entry. A platform handler that has its own IRQ/BRK work can test the flag and the B flag, and pass the `BRK` on to `DEBUG`. `DEBUG` expects A, X, Y and the stack exactly as they were at the `BRK`. A handler that works:

        irq:    pha
                txa
                pha
                tsx
                lda $0103,x     ; the stacked P
                and #$10        ; B flag: this is a BRK
                beq hw_irq      ; a hardware interrupt, not a BRK
                lda RUNFLAG
                beq platform_brk ; a BRK, but not from a program started by Krusader
                pla
                tax
                pla
                jmp DEBUG       ; registers and stack as at the BRK

  The flag is a hint. It is not set for a program started some other way (for example `300R` in WozMon), and a program that overwrites $F7 hides it. Without the flag, the platform can still point the vector straight at `DEBUG`, which is what the Apple 1 platform does. Device interrupts that are not handled by the platform must stay disabled, since `DEBUG` treats everything it receives as a `BRK`.
- **Lowercase.** The input routines only accept upper case letters, so `GETKEY` must convert lowercase to uppercase.
- **Backspace.** Krusader treats only `$08` (BS) as backspace. Terminals that send DEL (`$7F`) should be mapped to `$08` by `GETKEY`, or by the terminal settings. It is not done in Krusader to save code.
- **End of line.** Enter must come in as `$0D` (CR).

**`rom.asm`** is included at the end of `krusader.asm`. It holds whatever code the platform needs in the image (for example the monitor, a display driver, hardware initialisation, and the interrupt vectors). Put it in segments that `krusader.cfg` places at fixed addresses.

**`krusader.cfg`** is the ld65 configuration: where the ROM sits and its size, and the addresses of any fixed segments.

The ROM build only: the RAM build (`INROM=0`) of the original is not supported here.

## Status

The Apple 1 / Replica 1 platform is split out and builds. Another platform has not been built on real hardware, and the generic path (no WozMon, `SEND_LF`) has only been assembled, not run.

The Apple 1 image is no longer byte-identical to the original ROM, because the keyboard is now read through the `GETKEY` routine. It was checked by running both images in an emulator with the same typed session (new program, list, assemble, run, disassemble); the output is identical.

Formatting: labels in column 0 and ending in a colon, instructions in column 8, operands in column 12, trailing comments in column 32, spaces instead of tabs, lowercase directives. Comment text is unchanged.
