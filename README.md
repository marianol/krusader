# Krusader 1.3P 65C02.asm (portable version, work in progress)
*by [Mariano Luna](https://github.com/marianol)* 

`Krusader 1.3P 65C02.asm` is the file for the portable version, on the `portable` branch. It started as a copy of `Krusader 1.3 65C02.asm` and was reformatted for readability only: labels in column 0, instructions in column 8, operands in column 12, trailing comments in column 32, spaces instead of tabs, and lowercase directives. The comment text is untouched. The assembled output is still byte-identical to the original. Platform-specific changes will be made in this file; the other two source files are left untouched from the ca65 port.

## KRUSADER ca65 port

Both source files (`Krusader 1.3 65C02.asm` and `krusader 1.3.asm`) were modified to assemble with the [cc65](https://cc65.github.io/) toolchain (`ca65`/`ld65`) instead of the Kowalski assembler. The generated code is unchanged: both builds are byte-identical to the Krusader ROM images (last 4 KB) in `ROM/`.

See [CA65_PORT.md](CA65_PORT.md) for the list of source changes, and [PORTING.md](PORTING.md) for the zero page map and platform dependencies (useful when moving to other 6502 SBCs).

Building (requires `ca65` and `ld65` on the PATH):

    ./build.sh          # 65C02 version (default)
    ./build.sh 6502     # NMOS 6502 version

Output goes to `out/` (`krusader-65c02.bin` or `krusader-6502.bin`). `krusader.cfg` is the linker configuration (4 KB ROM at `$F000`). Only the `INROM=1` configuration was verified.

---

# Original README

# Ken's Rather Useless Symbolic Assembly Development Environment for the Replica 1
_(c) 2009 Ken Wessen_

> Taken from http://school.anhb.uwa.edu.au/personalpages/kwessen/apple1/Krusader.htm Unclear what the exact license is.

KRUSADER is a program written to allow assembly language development on the Replica 1 -- an Apple 1 clone designed by Vince Briel, and described in the book Apple 1 Replica Creation: Back to the Garage by Tom Owad.

KRUSADER includes a simple shell and editor, a single-pass symbolic assembler, a disassembler, and an interactive debugger, and fits in just under 4K (so it is small enough to fit in the 8K of Replica 1 ROM along with the monitor and Apple BASIC). Although designed for the Replica 1/Apple 1, there is very little system dependent code, and since full source code is provided, KRUSADER can easily be adapted to any other 6502 based system. However, its limitations may mean it is not an appropriate tool in many cases (for example, it has no concept of a file-system and so would not be particularly suitable for use on an Apple II).

KRUSADER can assemble for either the 6502 or the 65C02, and handles a fairly standard and expressive syntax for its assembly source code. For users who are unfamiliar with the 6502 instruction set, I recommend this introduction by Andrew John Jacobs. On a Replica 1, KRUSADER can assemble over 200 lines of code per second, and given its 32K or RAM, the defaults provide space for up to 20K of tokenised source code, 8K of generated code, and up to 256 global symbols.




