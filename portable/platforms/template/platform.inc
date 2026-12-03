; KRUSADER - platform.inc (platform: TEMPLATE, a generic 6502 SBC with a 6850 UART)
;
; Everything the core (src/krusader.asm) needs to know about the hardware.
; It is included first, so it must contain definitions only: no code, no data.
; Edit every value below that does not match your board. See README.md in this folder.

; ---------------------------------------------------------------------------
; Segment that holds Krusader (the core code and rom.asm). It is "CODE" unless a
; link with other programs needs a unique name. krusader.cfg places it.
; ---------------------------------------------------------------------------
.define KRUSADER_SEGMENT "CODE"

; ---------------------------------------------------------------------------
; 1. Memory layout. High bytes only: the low byte of each area is $00.
;    The default suits a board with RAM at $0000-$7FFF.
; ---------------------------------------------------------------------------
CODE_PAGE     = $03             ; Where assembled code is stored. $0300 is just above the stack
SRC_PAGE      = $20             ; Where source is stored. It grows up from here
TABLE_PAGE    = $7C             ; Symbol table boundary. Needs about 1 KB above it, so the
                                ; RAM must reach $7FFF. Global symbols grow down from here

; ---------------------------------------------------------------------------
; 2. WozMon.
;    1: a WozMon with the standard entry points is in ROM at $FF00-$FFFF. Krusader then
;       uses PRBYTE ($FFDC) as OUTHEX and PRHEX ($FFE5) and does not include its own.
;    0: there is none. Krusader builds OUTHEX and PRHEX on top of your OUTCH.
; ---------------------------------------------------------------------------
WOZMON_IN_ROM = 0
; With WozMon at other addresses than the standard ones, say where its routines are:
; W_PRBYTE = $xxxx     ; print A as two hex digits (WozMon PRBYTE)
; W_PRHEX  = $xxxx     ; print the low nibble of A as a hex digit (WozMon PRHEX)

; ---------------------------------------------------------------------------
; 3. Console I/O.
;    Krusader needs two routines, which are labels in rom.asm. (If they live elsewhere,
;    for example in a ROM monitor, define them here instead: OUTCH = $xxxx.)
;      OUTCH   print the character in A. Preserve A, X and Y.
;      GETKEY  non-blocking read. C=1 and A=character if a key was pressed, C=0 if not.
;              Preserve X and Y. Return upper case, BS ($08) for backspace, CR ($0D) for Enter.
;    SEND_LF says what a new line needs.
; ---------------------------------------------------------------------------
SEND_LF       = 1               ; 1: new line sends CR+LF (terminals). 0: CR only

; ---------------------------------------------------------------------------
; 4. Monitor entry points.
;    The shell commands $ and ! (and the mini-monitor) use these, so both must exist
;    even if the board has no monitor. See rom.asm for the stubs used in this template.
;      MONTOR   where $ jumps to. It is entered with a JMP and never has to return.
;      GETLINE  a routine that reads one monitor line, runs it, then returns (RTS).
; ---------------------------------------------------------------------------
MONTOR        = SHELL           ; No monitor: $ just goes back to the Krusader shell
; GETLINE is a label in rom.asm
