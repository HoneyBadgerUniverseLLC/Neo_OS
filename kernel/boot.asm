; Neo/OS native W65C02 kernel prototype
; Experimental reset image, not a flashable firmware.
* = $8000
group = $ff00
function = $ff01
error = $ff02
param = $ff04
state = $0200
saved = $0201

reset:
    sei
    cld
    ldx #$ff
    txs
    stz state
    ldy #0
banner_loop:
    lda banner,y
    beq ready
    jsr putchar
    bcs fault
    iny
    bra banner_loop
ready:
    lda #1
    sta state
shell:
    jsr wait_idle
    bcs fault
    lda #1
    sta function
    lda #2
    sta group
    jsr wait_idle
    bcs fault
    lda error
    bne fault
    lda param
    beq shell
    cmp #$61
    bcc dispatch
    cmp #$7b
    bcs dispatch
    and #$df
dispatch:
    cmp #'H'
    beq help
    cmp #'V'
    beq version
    cmp #'C'
    beq clear
    bra shell
help:
    ldy #0
help_loop:
    lda help_text,y
    beq shell
    jsr putchar
    bcs fault
    iny
    bra help_loop
version:
    ldy #0
    bra banner_loop
clear:
    jsr wait_idle
    bcs fault
    lda #12
    sta function
    lda #2
    sta group
    jsr wait_idle
    bcs fault
    lda error
    bne fault
    bra shell
fault:
    lda #$ff
    sta state
halt:
    bra halt

putchar:
    sta saved
    jsr wait_idle
    bcs put_end
    lda saved
    sta param
    lda #6
    sta function
    lda #2
    sta group
    jsr wait_idle
    bcs put_end
    lda error
    beq put_end
    sec
put_end:
    rts

; Bounded poll, preserving X and Y.
wait_idle:
    phx
    phy
    ldx #$ff
    ldy #$ff
poll:
    lda group
    beq idle
    dex
    bne poll
    dey
    bne poll
    sec
    bra wait_end
idle:
    clc
wait_end:
    ply
    plx
    rts

nmi:
irq:
    rti
banner:
    .byte $4e,$65,$6f,$2f,$4f,$53,$20,$30,$2e,$31,$2d,$64,$65,$76,13,10,0
help_text:
    .byte $48,$3d,$48,$45,$4c,$50,$20,$56,$3d,$56,$45,$52,$20,$43,$3d,$43,$4c,$53,13,10,0
* = $fffa
    .word nmi, reset, irq
