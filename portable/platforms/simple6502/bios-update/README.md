# BIOS update for Krusader

The changes to make in the simple6502 BIOS repository (`firmware/`) so that Krusader can be built into the ROM. They are kept here, in one patch, to be applied when you do the BIOS update. It is made against BIOS v0.12.1 (`3db6f7d`).

    cd simple6502
    git apply /path/to/krusader/portable/platforms/simple6502/bios-update/bios-update.patch

`git apply --check` passes on the repository at v0.12.1. The BIOS tests pass with the patch, and a fresh clone with the patch builds the same ROM image that was tested with Krusader.

The BIOS already has what else Krusader needs: `BIOS_SERIAL_NIBBLE` (slot 18, the PRHEX), `BIOS_SERIAL_HEX` (the PRBYTE) and the serial routines. The patch only adds the BRK path and the way to start Krusader.

## What it changes

| File | Change |
|---|---|
| `BIOS.s`, `irq_handler` | After saving A, X and Y it checks the B flag of the pushed P. For a BRK it restores A, X and Y and does `JMP (BRK_VECTOR)`, so the handler gets the registers and the stack exactly as they were at the BRK. A hardware interrupt takes the old path, which gains 4 instructions (`TSX`, `LDA`, `AND`, `BEQ`, about 11 cycles) in the 10 ms tick. |
| `BIOS.s`, `reset` | Points `BRK_VECTOR` at `brk_default`, which is an `RTI`. A BRK still returns to the byte after its padding byte, as it did, until a program sets its own vector. |
| `BIOS.s`, `cmd_dispatch` | New monitor command `K`: start Krusader. |
| `bios_header.s` | One new jump table slot, 19, at the end (the table is append-only), and its assert. |
| `bios_jumptable.inc` | `BIOS_KRUSADER` ($8039), `BIOS_BRK_VECTOR` ($EC) and `KRUSADER_START` ($CC00). |
| `zeropage.s` | `BRK_VECTOR`, 2 bytes at $EC-$ED after `GETLINE_FLAGS`, in the BIOS system block. |
| `simple6502.cfg` | The `ROM` region shrinks to $8000-$CBFF. A `KRUSADER` region at $CC00-$DBFF has the segments `KRUSHEADER` and `KRUSADER`. |
| `make_rom.sh` | Assembles and links Krusader if it finds it (`KRUSADER_DIR`, default `./krusader`). Without it, it builds as before. |

## New jump table entry

| Address | Symbol | Routine |
|---|---|---|
| $8039 | `BIOS_KRUSADER` | Start Krusader. Does not return. |

## The BRK vector

`BIOS_BRK_VECTOR` ($EC, 2 bytes, low byte first) is where a BRK goes. It is useful for any program that wants BRK, not only Krusader. The handler is entered with A, X and Y as they were and P, PCL and PCH on the stack, and may do `RTI` to continue after the BRK (the byte after the padding byte). Krusader's entry sets it to its own handler.

## Things to know

- The `KRUSADER` region takes $CC00-$DBFF, so the BIOS code area is $8000-$CBFF (about 19 KB, the BIOS uses 1.2 KB). Krusader needs 3.8 KB of the 4 KB.
- `BIOS_KRUSADER` jumps to $CC00 whether or not Krusader is linked. Without it, `K` runs into the empty ROM.

## Docs to update when you apply it

- `README.md`: the jump table, the `K` monitor command, and the memory layout of the ROM.
- `docs/ZEROPAGE_MAP.md`: $EC-$ED is the BRK vector.
- `CHANGELOG.md`.
- `basic/`: nothing changes.

## Second patch: WozMon runs lines from IN_BUF (`wozmon-getline.patch`)

This is what makes Krusader's `!` command work. Apply it after the first one:

    git apply .../bios-update/bios-update.patch
    git apply .../bios-update/wozmon-getline.patch

The `!` command reads a monitor line, runs it, and comes back. `BIOS_SERIAL_GETLINE` reads the line into `IN_BUF`, but WozMon read its own lines and only ran them on the way to its own prompt. The patch makes WozMon use `BIOS_SERIAL_GETLINE` and splits its parser into a routine that can be called.

| File | Change |
|---|---|
| `wozmon_sbc.s` | The line input code (`NOTCR`, `GETLINE`, `BACKSPACE`, `NEXTCHAR`: the direct ACIA read, the upper case conversion, the backspace and ESC handling) is gone. The prompt loop is now `WARMWOZ`/`ESCAPE` (prints `\`), then `serial_getline` with `GETLINE_UPPER`, then `JSR WOZ_RUNLINE`, then back to the prompt if C=0 or straight to the next line if C=1. |
| `wozmon_sbc.s`, the parser | It starts at the new label `WOZ_RUNLINE` and returns instead of jumping. The line now ends with a null (the BIOS strips the CR), so `NEXTITEM` ends on `BNE`/`SEC RTS`. A line with something that is not a hex number or a command, which jumped to `ESCAPE`, now returns with C=0. |
| `BIOS.s`, `cmd_dispatch` | `R`, `L` and `S` end with `jmp WOZ_EXIT` instead of `jmp WARMWOZ`. `WOZ_EXIT` drops the return address of `cmd_dispatch` and returns from `WOZ_RUNLINE` with C=0, so WozMon still prints a new prompt, and Krusader's `!R` returns to the mini-monitor when the program ends with `RTS`. |
| `bios_header.s`, `bios_jumptable.inc` | Slot 20, `BIOS_WOZ_RUNLINE` ($803C): run the WozMon line in `IN_BUF`. C=1 when it ran to the end, C=0 for bad input. A, X and Y are not preserved. |

Krusader's `GETLINE` (`rom.asm`) is then `LDA #GETLINE_UPPER`, `JSR BIOS_SERIAL_GETLINE`, `JMP BIOS_WOZ_RUNLINE`.

What changes in WozMon, for the user:
- The WOZMON segment is 33 bytes smaller ($CD instead of $EE).
- ESC prints `*` and starts the line again (the BIOS routine), instead of printing `\` and a new line.
- Backspace and DEL erase the character on the screen.
- A line longer than 127 characters rings the bell and drops the extra characters.
- Everything else is the same: examine, store, block examine, `R`, `L`, `S`, `X`, `K`.

In Krusader, the `!` line is read like a WozMon line. Use an empty line to cancel.

Still possible, not in the patch: WozMon's `ECHO` writes straight to the ACIA with a delay loop. `serial_out` could replace it, and `serial_out_hex` could replace `PRBYTE` and `PRHEX`, which would free about 40 more bytes.
