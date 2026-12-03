# Porting notes: zero page map and platform dependencies
*by [Mariano Luna](https://github.com/marianol)*

> **Reference only.** These notes describe the original sources (`Krusader 1.3 65C02.asm` and `krusader 1.3.asm`, as ported to ca65). They are for anyone making changes based on the original files. The portable version (`Krusader 1.3P 65C02.asm` and its include files) has since been split up, so its layout, file names and defaults may differ from what is described here.

Reference documentation for porting Krusader to other 6502 SBCs. Derived from `Krusader 1.3 65C02.asm` (INROM=1, APPLE1=1, MINIMONITOR=1); the NMOS source differs where noted. Names are the source's equates.
This is a first draft and may have errors or omissions. This analysis was AI assisted.

## 1. Zero page map

`(ptr)` means the pair is used with `(zp),Y` or `(zp,X)`, so it must stay in zero page and the low byte must be followed by the high byte.

| Address | Name | Used by | Notes |
|---|---|---|---|
| $00-$26 | IOBUF | shell, tokeniser, parser | 39-byte (LINESZ=$27) line buffer. Layout below. |
| $04-$0A | LABEL | parser, `SHWMOD` | Label field, 6 chars + EOFLD. |
| $0B-$0E | MNE | parser, disassembler | Mnemonic field, 3 chars + EOFLD. |
| $0F-$1C | ARGS | shell, parser, `EVAL` | Argument field, up to 14 chars. Also the shell command line. |
| $1D-$26 | COMM | parser | Comment field, up to 10 chars. |
| $27-$28 | free | | Used by the Woz monitor (`STH`, `L`) when it runs. |
| $29-$2A | FREFTL/H (ptr) | assembler | Forward-reference table address. Aliased as FORMAT/LENGTH by the disassembler. |
| $2B | NFREF | assembler | Number of forward references. Aliased as COUNT. |
| $2C | RECNM | symbol search | Entries in table being searched. |
| $2D | RECSZ | symbol search | Entry size. |
| $2E | RECSIG | symbol search | Significant characters. |
| $2F | XSAV | misc | X save. |
| $30 | YSAV | `GETARG`, `DELETE` | Y save / arg count. |
| $31-$3B | free | | |
| $3C | CURMNE | assembler | Current mnemonic index. |
| $3D | CURADM | assembler | Current addressing mode. |
| $3E-$3F | LVALL/H | everywhere | Value accumulator. `JMP (LVALL)` is used by the `R` command. |
| $40-$41 | TBLL/H (ptr) | symbol search | Search table address. |
| $42-$43 | STRL/H | symbol search | Search string address. `(STRL),Y` is used. |
| $44 | SCRTCH | `BYT2HX`, `UPDTCL` | Scratch. |
| $45 | NPTCH | `PATCH` | Forward references left to patch. |
| $46-$47 | PTCHTL/H (ptr) | `PATCH`, `INITFR` | Forward reference being patched. |
| $48 | FLGSAV | `PATCH` | |
| $49-$4F | free | | |
| $50-$51 | MISCL/H (ptr) | editor, `MOVEDN/UP` | General pointer. Also `FROM`. |
| $52-$53 | MISC2L/H (ptr) | editor, `MOVEDN/UP` | General pointer. Also `TO`. |
| $54-$55 | TEMP1/TEMP2 | editor, parser | General purpose. Also `SIZEL`/`SIZEH` for the memory move. |
| $56-$57 | TEMP3/TEMP4 | `DELETE`, mnemonic code | Also `LMNE`/`RMNE`. |
| $58 | FRFLAG | assembler | Nonzero: forward references disallowed. |
| $59 | ERFLAG | shell | Nonzero: do not report the error line. |
| $5A | HADFRF | assembler | Nonzero: handled a forward reference. |
| $5B | PRFLAG | disassembler | Print flag. |
| $5C-$E8 | free | | The NMOS source's trace code uses $E0-$E8 (`XQT`). |
| $E9-$EA | GSYMTL/H (ptr) | symbol table | Global symbol table address. |
| $EB | NGSYM | symbol table | Global symbol count. |
| $EC-$ED | LSYMTL/H (ptr) | symbol table | Local symbol table address. |
| $EE | NLSYM | symbol table | Local symbol count. |
| $EF | free | | |
| $F0 | SAVP (REGS) | minimonitor | Saved P. |
| $F1 | SAVS | minimonitor | Saved S. |
| $F2 | SAVY | minimonitor | Saved Y. |
| $F3 | SAVX | minimonitor | Saved X. |
| $F4 | SAVA | minimonitor | Saved A. |
| $F5-$F6 | CURPCL/H (ptr) | assembler, minimonitor | Assembler PC and debugger PC. Aliased as PCL/PCH. |
| $F7 | free | | |
| $F8 | CODEH | assembler | Hi byte of the code area (low is $00). |
| $F9 | TABLEH | symbol table | Hi byte of the symbol table area. |
| $FA-$FB | LINEL/H | editor | Current line number. |
| $FC-$FD | CURLNL/H (ptr) | editor | Current source line address. |
| $FE-$FF | SRCSTL/H (ptr) | editor | Source start address. Low byte is forced to $00. |

Free zero page for your own use: $27-$28, $31-$3B, $49-$4F, $5C-$E8 (65C02 source), $EF, $F7. The Krusader variables are split into a low block ($00-$5B) and a high block ($E9-$FF) so they sit out of the way of monitors and BASIC.

### Layout constraints when relocating

- **IOBUF is addressed through the wrap in `IOBUF-1,X`.** The source writes `<(IOBUF-1),X`, which is `$FF,X`. This relies on zero-page,X wraparound, so IOBUF must stay at $00 unless that code is revisited (`FILBUF`, `INSSPC`, and the end of the tokeniser at the `DEX ; no args or comments` spot). The field offsets (LABEL, MNE, ARGS, COMM) are equates and can move together with it.
- **Contiguous groups.** The comments in the source require: GSYMTL..NLSYM (6 bytes, in order), REGS..CURPCH (SAVP, SAVS, SAVY, SAVX, SAVA, PCL, PCH, in that order; the debugger indexes them with `REGS-1,X` and the command letters `PSYXALH`), and LINEL..CURLNH (4 bytes).
- **Aliases.** FORMAT, LENGTH and COUNT are FREFTL, FREFTH and NFREF. Both uses are never live at the same time. LMNE and RMNE are TEMP3 and TEMP4.
- **`CODEH`, `TABLEH`, `SRCSTH`** are set once in `MAIN` (see section 2).

### Overlap with the WozMon

The Woz monitor in the ROM uses $24-$2B (`XAML`, `XAMH`, `STL`, `STH`, `L`, `H`, `YSAVM`, `MODEM`) and its input buffer `IN` at $0200-$027F. This overlaps IOBUF's tail ($24-$26, the end of the comment field) and the forward-reference variables ($29-$2B). It appears harmless in the shipped configuration, because those variables are only live inside the shell, assembler and disassembler, not while the monitor runs. I haven't tested this. If you swap in a different monitor, check this overlap.

## 2. Memory map

Defaults set in `MAIN` (high bytes only; low bytes are $00).

| Item | INROM=1 (ROM build) | INROM=0 (RAM build) |
|---|---|---|
| Krusader code | $F000-$FFFF | from $7100 (`SHELL` at $711C) |
| Code output (`CODEH`) | $0300 | $0300 |
| Source storage (`SRCSTH`) | $2000 up | $1D00 up |
| Symbol tables (`TABLEH`) | $7C00 | $6D00 |
| Stack | $0100-$01FF | $0100-$01FF |
| Woz monitor `IN` buffer | $0200-$027F | not present |

Symbol table area, from `TABLEH`:
- Global symbols grow **down** from `TABLEH`:$00 (8-bit count, so at most 256 globals).
- Local symbols are at `TABLEH`:$00 and up. `MAXSYM`=$20 entries of `SYMSZ`+2 = 8 bytes, so 256 bytes.
- Forward references start on the next page (`TABLEH`+1) and run up. `MAXFRF`=$55 entries of `SYMSZ`+3 = 9 bytes, so 765 bytes. (The source comment says 896 B.)

On a board with a different RAM size, check these first: `TABLEH` plus about 1 KB must fit in RAM, and `CODEH` must not collide with your own variables or stack.

## 3. Platform dependencies

Everything outside this list is plain 6502 code and makes no hardware assumptions.

### CPU
Krusader's own code uses only NMOS 6502 instructions, so both builds run on either CPU. The "65C02" in the name refers to the instruction set it can assemble and disassemble.

### I/O
Krusader needs three things from the host: get a character, put a character, and print hex.

| Routine | Role | Defined by |
|---|---|---|
| `GETCH` | Blocking key read. Waits on `KBDRDY`, returns the character in A with the high bit masked by `INMASK` ($7F). | Krusader source, uses `KBD`/`KBDRDY`. |
| `OUTCH` | Print the character in A. | Woz monitor ($FFEF on Apple 1). |
| `PRHEX` | Print the low nibble of A as a hex digit. | Woz monitor ($FFE5). |
| `OUTHEX` | Print A as two hex digits. | Woz monitor ($FFDC). |
| `CRLF` | New line. Sends CR only when `APPLE1=1`, otherwise CR then LF. | Krusader source. |

For a different SBC the least work is to set `APPLE1=0` and fill in the `.else` branch: `IOMEM` ($E000 default), `PUTCH`=IOMEM+1, `KBD`/`KBDRDY`=IOMEM+4. In that branch `GETCH` waits for `KBDRDY` to become nonzero (`BEQ GETCH`). Alternatively, replace `GETCH`, `OUTCH`, `PRHEX` and `OUTHEX` with calls to your monitor.

Characters: backspace is `BS`=$08 in Krusader, but the Woz monitor's own line editor uses `BSA1`='_' (see `.if INROM`). CR is $0D. Input is masked to 7 bits.

### Woz monitor and minimonitor
- `MINIMONITOR = INROM & 1`, so it only exists in the ROM build. It adds the debugger (`P S Y X A L H` register/PC edit commands, `R` resume, `!` run a monitor line, `$` enter the monitor).
- `MONTOR` is `ESCAPE` (the Woz monitor prompt) in ROM and `$FF1F` in the RAM build.
- `!` calls `GETLINE`, which is part of the Woz monitor code in this source. It does not work in the RAM build (the NMOS source notes this).
- Apple 1 hardware setup is in the monitor's `RESET`: PIA `DSP` $D012, `DSPCR` $D013, `KBD` $D010, `KBDRDY` $D011. Replace this with your board's initialisation.

### Vectors (ROM build, $FFFA-$FFFF)
| Vector | Value | Meaning |
|---|---|---|
| NMI | $0F00 | Jump point for a user NMI handler in RAM. |
| RESET | `RESET` | Woz monitor reset (initialises the PIA). |
| IRQ/BRK | `DEBUG` | Enters the minimonitor and shows the registers. |

`BRKAS2=1` makes the assembler emit `BRK` as two $00 bytes. This lets the debugger return from `BRK` without adjusting the saved PC. If set to 0, `DEBUG` subtracts 1 from the pushed PC instead.

### Entry points
ROM build addresses, from the linker label output:

| Label | 65C02 | NMOS |
|---|---|---|
| `MAIN` | $F000 | $F000 |
| `SHELL` | $F01C | $F01C |
| `MOVEDN` | $F204 | $F204 |
| `DSMBL` | $FAEA | $FACA |
| `DEBUG` | $FE03 | $FE14 |
| `XBRK` (debugger re-entry) | n/a | $FE1E |
| `SHOW` | $FE16 | $FE57 |
| `RESET` | $FF00 | $FF00 |
| `ESCAPE` (monitor prompt) | $FF0F | $FF0F |
| `GETLINE` | $FF1B | $FF1B |

The source header gives the RAM-build equivalents (`SHELL` $711C, `MOVEDN` $7304, and so on).


### Assembly switches
| Switch | Default | Effect |
|---|---|---|
| `APPLE1` | 1 | Apple 1 I/O (CR only, PIA keyboard flag in bit 7). 0 selects generic memory-mapped I/O. |
| `INROM` | 1 | ROM build at $F000 (includes Woz monitor and vectors). 0 builds a RAM version at $7100. |
| `TABTOSPACE` | 1 | Tab characters in input are converted to spaces. |
| `UNK_ERR_CHECK` | 0 | Extra unknown-symbol error check. |
| `MINIMONITOR` | `INROM & 1` | Include the debugger. |
| `BRKAS2` | 1 | See vectors above. |
| `DOTRACE` (NMOS only) | `MINIMONITOR & 1` | Include the `T` trace command. Uses $E0-$E8. |

Only the default configuration is verified (byte-identical to the shipped ROM). Other combinations assemble but are untested here.
