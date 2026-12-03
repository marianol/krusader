; KRUSADER - platform.inc (platform: Apple 1 / Replica 1)
; Everything the core (src/krusader.asm) needs to know about this hardware.
; Included first by krusader.asm; contains definitions only, no code or data.
; Companion files in this folder: rom.asm (platform code) and krusader.cfg (linker layout).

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
; Console I/O
; ---------------------------------------------------------------------------
OUTCH         = $FFEF           ; Routine that prints the character in A (WozMon ECHO)
KBD           = $D010           ; Keyboard data register
KBDRDY        = $D011           ; Keyboard status register
KBD_READY_NEG = 1               ; 1: key ready when KBDRDY bit 7 is set. 0: when KBDRDY is nonzero
INMASK        = $7F             ; Mask applied to characters read (Apple 1 keyboard sets bit 7). $FF for none
SEND_LF       = 0               ; 1: a new line sends CR+LF. 0: CR only (the Apple 1 display does the line feed)

; ---------------------------------------------------------------------------
; Monitor entry points, used by the mini-monitor $ and ! commands
; ---------------------------------------------------------------------------
MONTOR        = ESCAPE          ; Enter the monitor (a label in rom.asm)
; GETLINE (read and run one monitor line, then return) must also be a label provided by rom.asm
