# BIOS update for Krusader

The changes to make in the simple6502 BIOS repository (`firmware/`) so that Krusader can be built into the ROM. They are kept here, in one patch, to be applied when you do the BIOS update. It is made against BIOS v0.13.0 (`8015751`).

    cd simple6502
    git apply /path/to/krusader/portable/platforms/simple6502/bios-update/bios-update.patch

`git apply --check` passes on the repository at v0.13.0. The BIOS tests pass with the patch, and a fresh clone with the patch builds the same ROM image that was tested with Krusader.

The BIOS already has what else Krusader needs: `BIOS_SERIAL_NIBBLE` (the PRHEX), `BIOS_SERIAL_HEX` (the PRBYTE), the serial routines, and `BIOS_SERIAL_GETLINE` with `BIOS_WOZ_RUNLINE` for the `!` command. The patch only adds the BRK path and the way to start Krusader.

## What it changes

| File | Change |
|---|---|
| `BIOS.s`, `irq_handler` | After saving A, X and Y it checks the B flag of the pushed P. For a BRK it restores A, X and Y and does `JMP (BRK_VECTOR)`, so the handler gets the registers and the stack exactly as they were at the BRK. A hardware interrupt takes the old path, which gains 4 instructions (`TSX`, `LDA`, `AND`, `BEQ`, about 11 cycles) in the 10 ms tick. |
| `BIOS.s`, `reset` | Points `BRK_VECTOR` at `brk_default`, which is an `RTI`. A BRK still returns to the byte after its padding byte, as it did, until a program sets its own vector. |
| `BIOS.s`, `cmd_dispatch` | New monitor command `K`: start Krusader. |
| `bios_header.s` | One new jump table slot, 20, at the end (the table is append-only), and its assert. |
| `bios_jumptable.inc` | `BIOS_KRUSADER` ($803C), `BIOS_BRK_VECTOR` ($EC) and `KRUSADER_START` ($CC00). |
| `zeropage.s` | `BRK_VECTOR`, 2 bytes at $EC-$ED after `GETLINE_FLAGS`, in the BIOS system block. |
| `simple6502.cfg` | The `ROM` region shrinks to $8000-$CBFF. A `KRUSADER` region at $CC00-$DBFF has the segments `KRUSHEADER` and `KRUSADER`. |
| `make_rom.sh` | Links Krusader if it can. `KRUSADER_OBJ=/path/to/krusader.o` links the object built by the Krusader repository (`portable/out/simple6502/krusader.o`, it is committed there). Otherwise it assembles the source from `KRUSADER_DIR` (default `./krusader`). With neither, it builds as before. |

## New jump table entry

| Address | Symbol | Routine |
|---|---|---|
| $803C | `BIOS_KRUSADER` | Start Krusader. Does not return. |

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

## `!` and the BIOS WozMon

Krusader's `GETLINE` (`rom.asm`) reads the line with `BIOS_SERIAL_GETLINE` (upper case) and runs it with `BIOS_WOZ_RUNLINE` at `IN_BUF`, both already in v0.13.0. An empty line cancels. `IN_BUF` ($0200) is defined again in the platform's `platform.inc`; it has to match the BIOS. A public `BIOS_IN_BUF` in `bios_jumptable.inc` would remove that copy.
