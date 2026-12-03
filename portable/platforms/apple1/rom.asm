; KRUSADER - rom.asm (platform: Apple 1 / Replica 1)
; Platform code that is included at the end of krusader.asm:
;   - the Woz Monitor, modified by Ken Wessen to support the mini-monitor
;     ! command, including the Apple 1 display driver (PIA)
;   - the interrupt vectors
; GETKEY is the Apple 1 keyboard routine. The segments below are placed at fixed
; addresses by krusader.cfg.
; Apple 1 keyboard: PIA port A
KBD           = $D010           ; Keyboard data. Bit 7 is always set
KBDRDY        = $D011           ; Keyboard status. Bit 7 is set when a key is waiting
GETKEY:                         ; Non-blocking key read: C=1 and A=key, or C=0 if none
        CLC
        LDA KBDRDY
        BPL @DONE
        LDA KBD
        AND #$7F                ; Remove the keyboard strobe bit
        SEC
@DONE:  RTS
;-------------------------------------------------------------------------
;
;  The WOZ Monitor for the Apple 1
;  Written by Steve Wozniak 1976
;  Minor adjustments by Ken Wessen to support the minimonitor ! command
;  Standard entry points are unchanged
;
;-------------------------------------------------------------------------

.segment "WOZMON"
BSA1          = '_'             ;$08            ; backspace

XAML          = $24             ;  Last "opened" location Low
XAMH          = $25             ;  Last "opened" location High
STL           = $26             ;  Store address Low
STH           = $27             ;  Store address High
L             = $28             ;  Hex value parsing Low
H             = $29             ;  Hex value parsing High
YSAVM         = $2A             ;  Used to see if hex value is given
MODEM         = $2B             ;  $00=XAM, $7F=STOR, $AE=BLOCK XAM

IN            = $0200           ;  Input buffer to $027F

;KBD             =     $D010           ;  PIA.A keyboard input
;KBDCR           =     $D011           ;  PIA.A keyboard control register
DSP           = $D012           ;  PIA.B display output register
DSPCR         = $D013           ;  PIA.B display control register

MONPROMPT     = '\'             ;  Prompt character


RESET:  CLD                     ;  Clear decimal arithmetic mode
        CLI
        LDY #$7F                ;  Mask for DSP data direction reg
        STY DSP                 ;   (DDR mode is assumed after reset)
        LDA #$A7                ;  KBD and DSP control register mask
        STA KBDRDY              ;  Enable interrupts, set CA1, CB1 for
        STA DSPCR               ;   positive edge sense/output mode.


ESCAPE: LDA #MONPROMPT          ;  Print prompt character
        JSR ECHO                ;  Output it.
GET:                            ;JSR    CRLF
        JSR GETLINE
        BCC ESCAPE
        BCS GET
GETLINE:
        JSR CRLF
        LDY #0+1                ;  Start a new input line
BACKSPACE:
        DEY                     ;  Backup text index
        BMI GETLINE             ;  Oops, line's empty, reinitialize
NEXTCHAR:
        JSR GETCH1
        STA IN,Y                ;  Add to text buffer
        CMP #CR
        BEQ @CONT
        CMP #BSA1               ;  Backspace key?
        BEQ BACKSPACE           ;  Yes
        CMP #ESC                ;  ESC?
        BEQ ESCAPE              ;  Yes
        INY                     ;  Advance text index
        BPL NEXTCHAR            ;  Auto ESC if line longer than 127
@CONT:                          ;  Line received, now let's parse it
        LDY #<-1                ;  Reset text index
        LDA #0                  ;  Default mode is XAM
        TAX                     ;  X=0
SETSTOR:
        ASL                     ;  Leaves $7B if setting STOR mode
SETMODE:
        STA MODEM               ;  Set mode flags
BLSKIP: INY                     ;  Advance text index
NEXTITEM:
        LDA IN,Y                ;  Get character
        CMP #CR
        BNE @CONT
        SEC
        RTS
@CONT:  ORA #$80
        CMP #'.'+$80
        BCC BLSKIP              ;  Ignore everything below "."!
        BEQ SETMODE             ;  Set BLOCK XAM mode ("." = $AE)
        CMP #':'+$80
        BEQ SETSTOR             ;  Set STOR mode! $BA will become $7B
        CMP #'R'+$80
        BEQ RUNM                ;  Run the program! Forget the rest
        STX L                   ;  Clear input value (X=0)
        STX H
        STY YSAVM               ;  Save Y for comparison
NEXTHEX:
        LDA IN,Y                ;  Get character for hex test
        EOR #$30                ;  Map digits to 0-9
        CMP #$0A                ;  Is it a decimal digit?
        BCC DIG                 ;  Yes!
        ADC #$88                ;  Map letter "A"-"F" to $FA-FF
        CMP #$FA                ;  Hex letter?
        BCC NOTHEX              ;  No! Character not hex
DIG:    ASL
        ASL                     ;  Hex digit to MSD of A
        ASL
        ASL
        LDX #4                  ;  Shift count
HEXSHIFT:
        ASL                     ;  Hex digit left, MSB to carry
        ROL L                   ;  Rotate into LSD
        ROL H                   ;  Rotate into MSD's
        DEX                     ;  Done 4 shifts?
        BNE HEXSHIFT            ;  No, loop
        INY                     ;  Advance text index
        BNE NEXTHEX             ;  Always taken
NOTHEX: CPY YSAVM               ;  Was at least 1 hex digit given?
        BNE @CONT
        CLC                     ;  No! Ignore all, start from scratch
        RTS
@CONT:  BIT MODEM               ;  Test MODE byte
        BVC NOTSTOR             ;  B6=0 is STOR, 1 is XAM or BLOCK XAM
        LDA L                   ;  LSD's of hex data
        STA (STL,X)             ;  Store current 'store index'(X=0)
        INC STL                 ;  Increment store index.
        BNE NEXTITEM            ;  No carry!
        INC STH                 ;  Add carry to 'store index' high
TONEXTITEM:
        JMP NEXTITEM            ;  Get next command item.
RUNM:   JMP (XAML)              ;  Run user's program
NOTSTOR:
        BMI XAMNEXT             ;  B7 = 0 for XAM, 1 for BLOCK XAM
        LDX #2                  ;  Copy 2 bytes
SETADR: LDA L-1,X               ;  Copy hex data to
        STA STL-1,X             ;   'store index'
        STA XAML-1,X            ;   and to 'XAM index'
        DEX                     ;  Next of 2 bytes
        BNE SETADR              ;  Loop unless X = 0
NXTPRNT:
        BNE PRDATA              ;  NE means no address to print
        JSR CRLF
        LDA XAMH                ;  Output high-order byte of address
        JSR PRBYTE
        LDA XAML                ;  Output low-order byte of address
        JSR PRBYTE
        LDA #':'                ;  Print colon
        JSR ECHO
PRDATA: JSR OUTSP
        LDA (XAML,X)            ;  Get data from address (X=0)
        JSR PRBYTE              ;  Output it in hex format
XAMNEXT:
        STX MODEM               ;  0 -> MODE (XAM mode).
        LDA XAML                ;  See if there's more to print
        CMP L
        LDA XAMH
        SBC H
        BCS TONEXTITEM          ;  Not less! No more data to output
        INC XAML                ;  Increment 'examine index'
        BNE MOD8CHK             ;  No carry!
        INC XAMH
MOD8CHK:
        LDA XAML                ;  If address MOD 8 = 0 start new line
        AND #$07
        BPL NXTPRNT             ;  Always taken.


.segment "WOZIO"
PRBYTE: PHA                     ; Print 1 hex byte.
        LSR
        LSR
        LSR
        LSR
        JSR WOZ_PRHEX
        PLA
WOZ_PRHEX:
        AND #$0F                ; Print 1 hex digit
        ORA #$30
        CMP #$3A
        BCC ECHO
        ADC #$06
ECHO:   BIT DSP                 ;  DA bit (B7) cleared yet?
        BMI ECHO                ;  No! Wait for display ready
        STA DSP                 ;  Output character. Sets DA
        RTS
; Krusader reaches these three routines by their standard WozMon addresses
; (OUTCH, OUTHEX and PRHEX), so make sure they are where it expects them.
.assert ECHO = OUTCH, error, "WozMon ECHO is not at OUTCH"
.assert PRBYTE = OUTHEX, error, "WozMon PRBYTE is not at OUTHEX"
.assert WOZ_PRHEX = PRHEX, error, "WozMon PRHEX is not at PRHEX"
.segment "VECTORS"
.if MINIMONITOR
        .word $0F00             ; NMI: jump point for a user handler in RAM
        .word RESET             ; RESET
        .word DEBUG             ; IRQ/BRK: mini-monitor
.endif
