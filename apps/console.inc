; SPDX-License-Identifier: GPL-3.0-only
; Neo6502 mailbox console, bounded transaction wait. No Gizmo hardware registers.
neo_group = $ff00
neo_fn = $ff01
neo_err = $ff02
neo_p0 = $ff04
; X=byte, preserve registers and flags. On error latch fault.
neo_putx:
    php
    pha
    phx
    phy
    cld
    lda neo_fault
    bne neo_put_done
    jsr neo_idle
    bcs neo_put_fail
    stx neo_p0
    ldx #6
    jsr neo_call
    bcc neo_put_done
neo_put_fail:
    inc neo_fault
neo_put_done:
    ply
    plx
    pla
    plp
    rts
; A=byte or Escape on transport failure; preserve X/Y.
neo_get:
    jsr neo_poll
    beq neo_get
    rts
; A=0 when no key is ready; Escape on transport failure.
neo_poll:
    phx
    phy
    cld
    lda neo_fault
    bne neo_get_fail
    ldx #1
    jsr neo_call
    bcs neo_get_fail
    lda neo_p0
    bra neo_get_done
neo_get_fail:
    lda #1
    sta neo_fault
    lda #27
neo_get_done:
    ply
    plx
    cmp #0
    rts
neo_clear:
    php
    pha
    phx
    phy
    ldx #12
    jsr neo_call
    bcc neo_clear_done
    lda #1
    sta neo_fault
neo_clear_done:
    ply
    plx
    pla
    plp
    rts
neo_call:
    jsr neo_idle
    bcs neo_call_done
    stx neo_fn
    lda #2
    sta neo_group
    jsr neo_idle
    bcs neo_call_done
    lda neo_err
    beq neo_call_done
    sec
neo_call_done:
    rts
neo_idle:
    phx
    phy
    ldx #$ff
    ldy #$ff
neo_idle_loop:
    lda neo_group
    beq neo_idle_ok
    dex
    bne neo_idle_loop
    dey
    bne neo_idle_loop
    sec
    bra neo_idle_done
neo_idle_ok:
    clc
neo_idle_done:
    ply
    plx
    rts
neo_fault: .byte 0
