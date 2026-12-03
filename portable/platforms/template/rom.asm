; KRUSADER - rom.asm (platform: TEMPLATE, a generic 6502 SBC with a 6850 UART)
;
; Included at the end of krusader.asm, so the core's symbols (MAIN, SHELL, DEBUG,
; RUNFLAG, BS, ...) are all available here. Put the platform's own code and data here:
;   - hardware definitions and initialisation
;   - OUTCH and GETKEY
;   - the GETLINE routine (a stub if there is no monitor)
;   - the interrupt handlers and the vectors
; The code below goes in the default CODE segment, straight after Krusader. The vectors
; get their own segment because krusader.cfg places them at $FFFA.

; ---------------------------------------------------------------------------
; Hardware: a 6850 UART at $A000. Change this to your device.
; ---------------------------------------------------------------------------
UART_CTRL     = $A000           ; Control (write) and status (read)
UART_DATA     = $A001           ; Data
UART_RDRF     = %00000001       ; Status: receive data register full
UART_TDRE     = %00000010       ; Status: transmit data register empty

; ---------------------------------------------------------------------------
; OUTCH: print the character in A. Must preserve A, X and Y.
; ---------------------------------------------------------------------------
OUTCH:
        PHA
@WAIT:  LDA UART_CTRL
        AND #UART_TDRE
        BEQ @WAIT               ; wait until the transmitter is ready
        PLA
        STA UART_DATA
        RTS

; ---------------------------------------------------------------------------
; GETKEY: non-blocking read of the keyboard. Must preserve X and Y.
;   C=1 and the character in A if a key was pressed, C=0 (A undefined) if not.
; The conversions Krusader relies on are done here:
;   lowercase -> uppercase (it only accepts upper case letters)
;   DEL ($7F) -> BS ($08)  (it only treats $08 as backspace)
; Enter must arrive as CR ($0D). Line feeds are dropped by Krusader's GETCH.
; ---------------------------------------------------------------------------
GETKEY:
        LDA UART_CTRL
        LSR                     ; RDRF (bit 0) into C
        BCC @DONE               ; no character: return with C=0
        LDA UART_DATA
        AND #$7F                ; 7-bit ASCII
        CMP #$7F                ; DEL?
        BNE @CASE
        LDA #BS                 ; yes, make it a backspace
        BNE @KEY                ; always taken
@CASE:  CMP #'a'
        BCC @KEY
        CMP #'z'+1
        BCS @KEY
        AND #$DF                ; lowercase to uppercase
@KEY:   SEC
@DONE:  RTS

; ---------------------------------------------------------------------------
; GETLINE: used by the shell ! command. A board with a monitor would read a line,
; run it as a monitor command and return here with RTS. This template has no monitor,
; so ! does nothing.
; ---------------------------------------------------------------------------
GETLINE:
        RTS

; ---------------------------------------------------------------------------
; RESET: initialise the hardware, then start Krusader.
; Krusader never sets up the hardware itself. Anything the board needs (UART,
; PIA, memory mapping, ...) must be done before MAIN runs.
; ---------------------------------------------------------------------------
RESET:
        SEI                     ; Krusader does not use interrupts
        CLD
        LDX #$FF
        TXS
        LDA #$03                ; 6850 master reset
        STA UART_CTRL
        LDA #$15                ; 8 data bits, no parity, 1 stop bit, divide by 16
        STA UART_CTRL
        JMP MAIN                ; start Krusader (or enter your monitor here instead)

; ---------------------------------------------------------------------------
; IRQ/BRK. Krusader's debugger (DEBUG) is entered by a BRK, so this handler sends a BRK to
; it when the BRK came from a program started by Krusader (RUNFLAG is nonzero). Everything
; else is the platform's business. If the board has no other use for IRQ/BRK, the
; vector can simply point at DEBUG instead.
; ---------------------------------------------------------------------------
IRQ:
.if MINIMONITOR
        PHA
        TXA
        PHA
        TSX
        LDA $0103,X             ; the stacked P
        AND #$10                ; B flag set: this was a BRK
        BEQ @HW                 ; no: a hardware interrupt
        LDA RUNFLAG
        BEQ @OWN                ; a BRK, but not from a program started by Krusader
        PLA
        TAX
        PLA
        JMP DEBUG               ; A, X, Y and the stack are as they were at the BRK
@HW:                            ; handle your hardware interrupts here
@OWN:                           ; handle your own BRKs here
        PLA
        TAX
        PLA
.endif
NMI:
        RTI

.segment "VECTORS"
        .word NMI               ; $FFFA NMI
        .word RESET             ; $FFFC RESET
        .word IRQ               ; $FFFE IRQ/BRK
