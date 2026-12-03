; KRUSADER - platform.inc (platform: Apple 1 / Replica 1)
; Everything the core (src/krusader.asm) needs to know about this hardware.
; Included first by krusader.asm; contains definitions only, no code or data.
; Companion files in this folder: rom.asm (platform code) and krusader.cfg (linker layout).

; ---------------------------------------------------------------------------
; Segment that holds Krusader (the core code and rom.asm). It is "CODE" unless a
; link with other programs needs a unique name. krusader.cfg places it.
; ---------------------------------------------------------------------------
.define KRUSADER_SEGMENT "CODE"

; ---------------------------------------------------------------------------
; Memory layout. High bytes only, the low bytes are $00.
; ---------------------------------------------------------------------------
CODE_PAGE     = $03             ; where assembled code is stored
SRC_PAGE      = $20             ; where source code is stored (grows up)
TABLE_PAGE    = $7C             ; local/global symbol table boundary (globals grow down)

; ---------------------------------------------------------------------------
; WozMon
; 1 = a WozMon with the standard entry points is in ROM at $FF00-$FFFF.
;     Krusader then uses ECHO ($FFEF) as OUTCH, PRBYTE ($FFDC) as OUTHEX and
;     PRHEX ($FFE5), and does not include its own hex printing routines.
; 0 = no WozMon. Krusader includes OUTHEX and PRHEX, built on OUTCH.
; ---------------------------------------------------------------------------
WOZMON_IN_ROM = 1

; ---------------------------------------------------------------------------
; Console I/O. The platform provides two routines and initialises its own hardware.
;   OUTCH   Print the character in A. Waits until the device is ready.
;           Must preserve A, X and Y.
;   GETKEY  Non-blocking key read. Returns C=1 and the character in A if a key was
;           pressed, or C=0 (A undefined) if not. Must preserve X and Y.
;           It should convert lowercase to uppercase, return backspace as $08 (BS)
;           and the end of line as $0D (CR). Line feeds are dropped by Krusader.
; OUTCH is an address here because WozMon's ECHO is used. GETKEY is a label in rom.asm.
; ---------------------------------------------------------------------------
OUTCH         = $FFEF           ; WozMon ECHO
SEND_LF       = 0               ; 1: a new line sends CR+LF. 0: CR only (the Apple 1 display does the line feed)

; ---------------------------------------------------------------------------
; Monitor entry points, used by the mini-monitor $ and ! commands
; ---------------------------------------------------------------------------
MONTOR        = ESCAPE          ; Enter the monitor (a label in rom.asm)
; GETLINE (read and run one monitor line, then return) must also be a label provided by rom.asm
