# Template platform

A starting point for porting Krusader to a new 6502 board. It describes a made-up but typical machine:

- RAM at $0000-$7FFF, 4 KB of ROM at $F000-$FFFF
- a 6850 UART at $A000 as the console
- no monitor in ROM

It builds, and it was run in an emulator: it accepts lowercase typing, handles DEL, and talks through the UART. It has not been run on real hardware.

## Starting a new platform

1. Copy this folder: `cp -r platforms/template platforms/myboard`
2. Edit the three files below, following the notes.
3. Build with `./build.sh myboard`. The result is `out/myboard/krusader.bin`.

The core (`src/`) is never edited for a new board. If you need to change something there, that is a gap in the platform interface, and worth fixing in the core for everybody.

## The three files

### `platform.inc`: definitions only

Included first. It must not contain code or data. It sets:

| Symbol | What to put |
|---|---|
| `CODE_PAGE` | High byte of where assembled programs are stored (low byte is $00). It must be RAM that your programs can use. Default $03. |
| `SRC_PAGE` | High byte of where the source is stored. It grows upwards. Needs a large block of free RAM above it. Default $20. |
| `TABLE_PAGE` | High byte of the symbol table boundary. Global symbols grow down from it, and about 1 KB above it holds the local symbols and forward references. Default $7C, so RAM must reach $7FFF. |
| `WOZMON_IN_ROM` | 1 if a WozMon is in ROM, 0 if not. With 1 Krusader uses its `PRBYTE` and `PRHEX` (at $FFDC and $FFE5, or at the addresses you give in `W_PRBYTE` and `W_PRHEX`). With 0 it includes its own. |
| `KRUSADER_SEGMENT` | The segment that holds Krusader. `"CODE"` is fine unless you link with other programs. |
| `SEND_LF` | 1 if the console needs CR+LF for a new line (most terminals), 0 for CR only. |
| `MONTOR` | Where the shell `$` command jumps. Never has to return. Without a monitor, use `SHELL`. |

The memory areas must not overlap each other, the stack ($0100-$01FF), or the zero page. Krusader's zero page use is listed in `src/zeropage.asm`.

`OUTCH`, `GETKEY` and `GETLINE` are labels in `rom.asm`. If they live elsewhere (for example in a monitor ROM), define them here as addresses, as the Apple 1 platform does for `OUTCH`.

### `rom.asm`: the platform's code

Included at the end of `src/krusader.asm`, so all of Krusader's symbols are available. It must provide:

| Item | Contract |
|---|---|
| Hardware init | Krusader never initialises hardware. Set up the UART or whatever you use before `MAIN` runs. |
| `OUTCH` | Print the character in A. Wait until the device is ready. Preserve A, X and Y. |
| `GETKEY` | Non-blocking key read. C=1 and the character in A if a key was pressed. C=0 (A undefined) if not. Preserve X and Y. |
| `GETLINE` | A routine that reads one monitor line, runs it, and returns with `RTS`. Used by the shell `!` command. A stub that only does `RTS` is fine if there is no monitor. |
| RESET | Initialise the hardware, then run Krusader: `JMP MAIN`. Or enter your own monitor, from which Krusader is started with `JMP $F000` (the ROM start). |
| IRQ/BRK | See below. |
| Vectors | NMI, RESET and IRQ/BRK at $FFFA-$FFFF, in the `VECTORS` segment. |

What `GETKEY` must do for the character:

- **Uppercase.** Krusader only accepts upper case letters. Convert `a`-`z` to `A`-`Z`.
- **Backspace.** Return `$08` for backspace. Terminals often send DEL (`$7F`), so convert it. If you leave it out, backspace types a character instead.
- **Enter** must be `$0D`. Line feeds (`$0A`) are dropped by Krusader, so a terminal that sends CR+LF works.
- **7 bits.** Remove the strobe bit on keyboards that set bit 7.

Interrupts and `BRK`:

- Krusader's debugger (`DEBUG`) is entered by a `BRK`. Every interrupt that reaches it is treated as a `BRK`, so device interrupts must be off, or handled by the platform before they get there.
- The simplest platform just points the IRQ/BRK vector at `DEBUG` (`.word DEBUG`).
- A platform with its own IRQ/BRK work can use the handler in this template. It passes a `BRK` to `DEBUG` only if the byte `RUNFLAG` says a program started from Krusader is running.
- The vector table must contain valid addresses even if you don't use an interrupt, so point it at an `RTI`.

Note that the sample programs in the manual call `JSR $FFEF`, the Apple 1 echo routine. On other boards, call your own `OUTCH` address instead.

### `krusader.cfg`: where things go in memory

The ld65 configuration. It says where the ROM sits and how large it is, and the address of every segment that has to be fixed:

- `CODE` starts at the beginning of the ROM, so `MAIN` is the first address of the ROM. It holds Krusader and the code from `rom.asm`.
- `VECTORS` must be at $FFFA.
- If your ROM is bigger or elsewhere, change `start` and `size` of `ROM`. For a ROM image that is loaded elsewhere, make sure the addresses match where it is mapped.
- Krusader needs just under 4 KB. The build fails if the code does not fit. This is the check that tells you that you have run out of room.
- If you use a monitor with fixed addresses (like the WozMon in the Apple 1 platform), give its segments `start = ...` as well. See `platforms/apple1/krusader.cfg`.

## Checking that it works

1. Reset the board. You should see `KRUSADER 65C02 BY KEN WESSEN 1.3` and the `?` prompt.
2. `N`, then type a short program. Lowercase should work and backspace should restart the line.
3. `L` (list), `A` (assemble), `R $300` (run).
4. A `BRK` in your program should enter the mini-monitor and show the registers (`A-41 X-01 ...`). `R` resumes.

## Other settings

The switches in `src/defines.asm` apply to every platform: `TABTOSPACE`, `UNK_ERR_CHECK`, `MINIMONITOR` and `BRKAS2`. `MINIMONITOR` needs `MONTOR` and `GETLINE` from the platform; the two shell commands `$` and `!` need them in any case.
