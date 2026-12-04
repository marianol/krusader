# Platform: simple6502 SBC

Krusader for [simple6502](https://github.com/marianol/simple6502): a 65C02 at 1.8432 MHz, 31.75 KB of RAM, a MC68B50 ACIA console, and a 32 KB ROM with the BIOS, MS BASIC and WozMon. Krusader lives in the ROM and uses the BIOS for the console.

This platform needs a small BIOS update on top of BIOS v0.13.0, a patch in [`bios-update/`](bios-update/README.md): the BRK path and the way to start Krusader. Until it is applied, this platform assembles but does not run.

## Files

| File | Purpose |
|---|---|
| `platform.inc` | Memory layout, WozMon routines, console, monitor entry. |
| `rom.asm` | The entry point, the BRK handler, `GETKEY` and `GETLINE`. |
| `zeropage.inc` | Krusader's zero page map for this board. |
| `krusader.cfg` | The BIOS's `simple6502.cfg` with the Krusader region added. |
| `include/bios_jumptable.inc` | A copy of the BIOS jump table include **with the update applied**, only so this repository builds on its own. When the BIOS builds Krusader it uses its own file. |
| `bios-update/` | The changes to make in the BIOS repository. |

## Memory

| Area | Address | Notes |
|---|---|---|
| Krusader | $CC00-$DBFF | 4 KB just below BASIC ($DC00). Entry point $CC00. About 250 bytes are free. |
| Assembled code | $0300 | Where the BIOS user programs go. |
| Source | $2000 up | |
| Local symbols | $7B00-$7BFF | |
| Forward references | $7C00-$7EFC | RAM ends at $7EFF, so `TABLE_PAGE` ($7B) is the highest possible. |
| Global symbols | grow down from $7B00 | At most 256. |
| WozMon input buffer | $0200-$027F | Untouched. |

BASIC takes the ROM up to the monitor, so Krusader is placed below it rather than next to WozMon. To move it, change the `KRUSADER` memory region in the cfg and `KRUSADER_START` in `bios_jumptable.inc`.

## Using it

From WozMon type `K` (or `CC00 R`). `$` in the Krusader shell goes back to WozMon, `K` returns to Krusader with the source intact. The shell `!` and the mini-monitor `!` read a WozMon line (examine, store, run), run it and come back. An empty line cancels.

The terminal must send CR for Enter. Lowercase is converted to uppercase and DEL is converted to backspace, by `GETKEY`. Line feeds are dropped.

The sample programs in the manual call `JSR $FFEF`. Here call `BIOS_SERIAL_OUT` ($8006).

## Console and WozMon routines

| Krusader | Provided by |
|---|---|
| `OUTCH` | `BIOS_SERIAL_OUT` ($8006). |
| `GETKEY` | `BIOS_SERIAL_POLL` ($8015), plus the conversions above. |
| `OUTHEX` (`W_PRBYTE`) | `BIOS_SERIAL_HEX` ($800F), as WozMon's `PRBYTE`. |
| `PRHEX` (`W_PRHEX`) | `BIOS_SERIAL_NIBBLE` ($8036). |
| `MONTOR` | `BIOS_MONITOR` ($8003). |
| `GETLINE` | `BIOS_SERIAL_GETLINE` ($8033) reads the line, then `BIOS_WOZ_RUNLINE` ($8039) runs it. |

`WOZMON_IN_ROM` is 1 with `W_PRBYTE` and `W_PRHEX` overridden, so Krusader carries no copy of the hex routines.

## Zero page

`zeropage.inc` is `src/zeropage.asm` with the global symbol table pointers moved from $E9-$EE to $5C-$61. The BIOS has `BASIC_STARTED` and `MACHINE_CONFIG` at $E9-$EA, `GETLINE_FLAGS` at $EB and the BRK vector at $EC-$ED. Krusader's variables overlap WozMon ($24-$2B), Intel HEX ($30-$35), the register print scratch ($40-$46) and BASIC ($4A-$DD), none of which run at the same time. After using Krusader, **BASIC must be cold started**, its variables are overwritten. The IOBUF at $00 is also used by the POST fault beacon, which only writes it when the POST fails.

Two asserts check that no Krusader variable is in $E0-$ED.

## BRK and the debugger

The BIOS IRQ handler jumps through `BIOS_BRK_VECTOR` ($EC) for a `BRK`. Krusader's entry sets it to `KBRK` (`rom.asm`), which goes to `DEBUG` when `RUNFLAG` is set (a program started from Krusader is running) and returns with `RTI` otherwise, as the BIOS does by default. Leaving Krusader does not restore the vector: it keeps behaving as the default unless `RUNFLAG` is still set.

## Building

    ./build.sh simple6502       # out/simple6502/krusader.bin, a 32 KB image with only Krusader in it

The build leaves `out/simple6502/krusader.o`, the object the BIOS build links, and `krusader.map`. Both are committed, with the `.bin`. To build the whole ROM, apply the BIOS update and run the BIOS's `make_rom.sh` in one of two ways:

    KRUSADER_OBJ=/path/to/portable/out/simple6502/krusader.o ./make_rom.sh   # link the committed object
    KRUSADER_DIR=/path/to/portable ./make_rom.sh                             # assemble from source

The object has the BIOS jump table addresses from `include/bios_jumptable.inc` built in, so it has to be rebuilt if the jump table changes.

## Tested

In an emulator (py65 with a simulated ACIA), with BIOS v0.13.0 and the update applied: BIOS boot, `K` from WozMon, entering, listing, assembling and running a program that prints through `BIOS_SERIAL_OUT`, a `BRK` into the mini-monitor and `R` back to the shell, `D` (hex through the BIOS routines), the mini-monitor `!` command (examine, store, an empty line, and running a program), `$` to WozMon and `K` back. The BIOS variables (`MACHINE_CONFIG`, `BASIC_STARTED`, `RAM_SIZE`) are unchanged afterwards. The BIOS tests (`test/run_tests.sh`) pass with the update. Not run on the board.
