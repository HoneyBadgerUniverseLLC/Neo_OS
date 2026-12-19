; SPDX-License-Identifier: GPL-3.0-only
; Copyright (c) 2026 Honey Badger Universe LLC
; Native Neo/OS desktop. Fixed entry $C000; return A=command, C=error.
* = $c000
.enc "none"
desktop_entry:
    cld
    stz neo_fault
    jsr neo_clear
    lda neo_fault
    bne desktop_fail
    jsr neo_idle
    bcs desktop_fail
    stz neo_p0
    ldx #19
    jsr neo_call
    bcs desktop_fail
    jsr desktop_paint
    bcs desktop_fail
desktop_input:
    jsr neo_get
    ldx neo_fault
    bne desktop_fail
    cmp #27
    beq desktop_shell
    cmp #13
    beq desktop_open
    cmp #9
    beq desktop_next
    cmp #4
    beq desktop_next
    cmp #1
    beq desktop_prev
    cmp #19
    beq desktop_down
    cmp #23
    beq desktop_up
    cmp #$61
    bcc desktop_hotkey
    cmp #$7b
    bcs desktop_hotkey
    and #$df
desktop_hotkey:
    ldx #8
desktop_match:
    cmp desktop_keys,x
    beq desktop_direct
    dex
    bpl desktop_match
    ; Original shell commands stay available; shell displays their results.
    cmp #$48
    beq desktop_exit
    cmp #$44
    beq desktop_exit
    cmp #$49
    beq desktop_exit
    cmp #$43
    beq desktop_exit
    bra desktop_input
desktop_shell:
    lda #$4c
    bra desktop_exit
desktop_direct:
    stx desk_sel
    bra desktop_exit
desktop_open:
    ldx desk_sel
    lda desktop_keys,x
desktop_exit:
    pha
    jsr neo_clear
    pla
    ldx neo_fault
    bne desktop_fail
    clc
    rts
desktop_fail:
    jsr neo_clear
    sec
    rts
desktop_next:
    lda desk_sel
    inc a
    bra desktop_wrap_hi
desktop_prev:
    lda desk_sel
    dec a
    bra desktop_wrap_lo
desktop_down:
    lda desk_sel
    clc
    adc #3
desktop_wrap_hi:
    cmp #9
    bcc desktop_move
    sec
    sbc #9
    bra desktop_move
desktop_up:
    lda desk_sel
    sec
    sbc #3
desktop_wrap_lo:
    bpl desktop_move
    clc
    adc #9
desktop_move:
    sta desk_new
    lda #9
    ldx #0
    jsr desk_color
    bcs desktop_fail
    jsr desk_selected
    bcs desktop_fail
    lda desk_new
    sta desk_sel
    lda #4
    ldx #0
    jsr desk_color
    bcs desktop_fail
    jsr desk_selected
    bcc desktop_input
    jmp desktop_fail
desktop_paint:
    lda #15
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<base
    ldx #>base
    ldy #1
    jsr desk_rect_list
    bcs paint_error
    lda #4
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<bars
    ldx #>bars
    ldy #2
    jsr desk_rect_list
    bcs paint_error
    lda #7
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<cards
    ldx #>cards
    ldy #9
    jsr desk_rect_list
    bcs paint_error
    lda #9
    ldx #0
    jsr desk_color
    bcs paint_error
    lda #<borders
    ldx #>borders
    ldy #18
    jsr desk_rect_list
    bcs paint_error
    lda #1
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons1
    ldx #>icons1
    ldy #8
    jsr desk_rect_list
    bcs paint_error
    lda #2
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons2
    ldx #>icons2
    ldy #17
    jsr desk_rect_list
    bcs paint_error
    lda #4
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons4
    ldx #>icons4
    ldy #20
    jsr desk_rect_list
    bcs paint_error
    lda #5
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons5
    ldx #>icons5
    ldy #10
    jsr desk_rect_list
    bcs paint_error
    lda #9
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons9
    ldx #>icons9
    ldy #9
    jsr desk_rect_list
    bcs paint_error
    lda #12
    ldx #1
    jsr desk_color
    bcs paint_error
    lda #<icons12
    ldx #>icons12
    ldy #7
    jsr desk_rect_list
    bcs paint_error
    ; Morpheus solid text forces zero (black) into glyph background pixels.
    ; Transparent text preserves the light tile background and black glyphs.
    lda #8
    ldx #0
    jsr desk_color
    bcs paint_error
    lda #<dark_labels
    ldx #>dark_labels
    ldy #18
    jsr desk_text_list
    bcs paint_error
    lda #7
    ldx #0
    jsr desk_color
    bcs paint_error
    lda #<light_labels
    ldx #>light_labels
    ldy #3
    jsr desk_text_list
    bcs paint_error
    lda #4
    ldx #0
    jsr desk_color
    bcs paint_error
    jmp desk_selected
paint_error:
    sec
    rts
desk_selected:
    ldx desk_sel
    lda border_lo,x
    pha
    lda border_hi,x
    tax
    pla
    ldy #2
    jmp desk_rect_list

; A=color X=fill; every parameter initialized.
desk_color:
    pha
    jsr neo_idle
    bcs desk_color_fail
    stz neo_p0
    pla
    sta neo_p0+1
    stx neo_p0+2
    lda #1
    sta neo_p0+3
    stz neo_p0+4
    ldx #1
    jmp desk_graphics
desk_color_fail:
    pla
    sec
    rts

; A/X table pointer, Y=count; no zero page use. Copy bounded records.
desk_rect_list:
    sta rect_read+1
    stx rect_read+2
desk_rect_next:
    jsr neo_idle
    bcs desk_list_fail
    ldx #0
rect_read:
    lda $ffff,x
    sta neo_p0,x
    inx
    cpx #8
    bne rect_read
    ldx #3
    jsr desk_graphics
    bcs desk_list_fail
    clc
    lda rect_read+1
    adc #8
    sta rect_read+1
    bcc rect_no_carry
    inc rect_read+2
rect_no_carry:
    dey
    bne desk_rect_next
    clc
    rts
desk_text_list:
    sta text_read+1
    stx text_read+2
desk_text_next:
    jsr neo_idle
    bcs desk_list_fail
    ldx #0
text_read:
    lda $ffff,x
    sta neo_p0,x
    inx
    cpx #6
    bne text_read
    ldx #6
    jsr desk_graphics
    bcs desk_list_fail
    clc
    lda text_read+1
    adc #6
    sta text_read+1
    bcc text_no_carry
    inc text_read+2
text_no_carry:
    dey
    bne desk_text_next
    clc
    rts
desk_list_fail:
    sec
    rts
desk_graphics:
    jsr neo_idle
    bcs desk_list_fail
    stx neo_fn
    lda #5
    sta neo_group
    jsr neo_idle
    bcs desk_list_fail
    lda neo_err
    bne desk_list_fail
    clc
    rts

desktop_keys: .byte 70,80,84,65,78,77,88,76,81
desk_sel: .byte 0
desk_new: .byte 0
border_lo: .byte <(borders+0),<(borders+16),<(borders+32),<(borders+48),<(borders+64),<(borders+80),<(borders+96),<(borders+112),<(borders+128)
border_hi: .byte >(borders+0),>(borders+16),>(borders+32),>(borders+48),>(borders+64),>(borders+80),>(borders+96),>(borders+112),>(borders+128)
base:
    .word 0,0,319,239
bars:
    .word 0,0,319,26
    .word 0,222,319,239
cards:
    .word 8,34,103,89
    .word 112,34,207,89
    .word 216,34,311,89
    .word 8,96,103,151
    .word 112,96,207,151
    .word 216,96,311,151
    .word 8,158,103,213
    .word 112,158,207,213
    .word 216,158,311,213
borders:
    .word 8,34,103,89
    .word 9,35,102,88
    .word 112,34,207,89
    .word 113,35,206,88
    .word 216,34,311,89
    .word 217,35,310,88
    .word 8,96,103,151
    .word 9,97,102,150
    .word 112,96,207,151
    .word 113,97,206,150
    .word 216,96,311,151
    .word 217,97,310,150
    .word 8,158,103,213
    .word 9,159,102,212
    .word 112,158,207,213
    .word 113,159,206,212
    .word 216,158,311,213
    .word 217,159,310,212
icons1:
    .word 254,166,265,169
    .word 254,170,257,173
    .word 262,170,265,173
    .word 254,174,257,177
    .word 262,174,273,177
    .word 254,178,257,181
    .word 262,178,269,181
    .word 254,182,265,185
icons2:
    .word 150,42,169,45
    .word 150,46,153,49
    .word 166,46,169,49
    .word 150,50,153,53
    .word 158,50,161,53
    .word 166,50,169,53
    .word 150,54,153,57
    .word 166,54,169,57
    .word 150,58,169,61
    .word 254,42,257,45
    .word 266,42,269,45
    .word 258,46,265,49
    .word 254,50,261,53
    .word 270,50,273,53
    .word 262,54,269,57
    .word 254,58,257,61
    .word 270,58,273,61
icons4:
    .word 50,42,57,45
    .word 46,46,65,49
    .word 46,50,49,53
    .word 62,50,65,53
    .word 46,54,49,57
    .word 62,54,65,57
    .word 46,58,65,61
    .word 46,104,65,107
    .word 46,108,49,111
    .word 62,108,65,111
    .word 46,112,65,115
    .word 46,116,49,119
    .word 54,116,57,119
    .word 62,116,65,119
    .word 46,120,65,123
    .word 54,166,57,169
    .word 50,170,53,173
    .word 46,174,65,177
    .word 58,178,61,181
    .word 54,182,57,185
icons5:
    .word 254,104,257,107
    .word 262,104,265,107
    .word 270,104,273,107
    .word 254,108,273,111
    .word 258,112,261,115
    .word 266,112,269,115
    .word 254,116,273,119
    .word 254,120,257,123
    .word 262,120,265,123
    .word 270,120,273,123
icons9:
    .word 150,166,169,169
    .word 150,170,153,173
    .word 166,170,169,173
    .word 150,174,157,177
    .word 166,174,169,177
    .word 150,178,153,181
    .word 158,178,161,181
    .word 166,178,169,181
    .word 150,182,169,185
icons12:
    .word 150,104,165,107
    .word 150,108,153,111
    .word 166,108,169,111
    .word 150,112,169,115
    .word 150,116,153,119
    .word 166,116,169,119
    .word 150,120,169,123
dark_labels:
    .word 14,41,dark_text0
    .word 41,71,dark_text1
    .word 118,41,dark_text2
    .word 145,71,dark_text3
    .word 222,41,dark_text4
    .word 231,71,dark_text5
    .word 14,103,dark_text6
    .word 26,133,dark_text7
    .word 118,103,dark_text8
    .word 145,133,dark_text9
    .word 222,103,dark_text10
    .word 246,133,dark_text11
    .word 14,165,dark_text12
    .word 23,195,dark_text13
    .word 118,165,dark_text14
    .word 130,195,dark_text15
    .word 222,165,dark_text16
    .word 225,195,dark_text17
dark_text0: .byte 3,91,70,93
dark_text1: .byte 5,70,73,76,69,83
dark_text2: .byte 3,91,80,93
dark_text3: .byte 5,80,73,76,79,84
dark_text4: .byte 3,91,84,93
dark_text5: .byte 11,84,69,83,83,69,82,65,71,82,73,68
dark_text6: .byte 3,91,65,93
dark_text7: .byte 10,67,65,76,67,85,76,65,84,79,82
dark_text8: .byte 3,91,78,93
dark_text9: .byte 5,78,79,84,69,83
dark_text10: .byte 3,91,77,93
dark_text11: .byte 6,77,69,77,79,82,89
dark_text12: .byte 3,91,88,93
dark_text13: .byte 11,68,73,65,71,78,79,83,84,73,67,83
dark_text14: .byte 3,91,76,93
dark_text15: .byte 10,84,69,88,84,32,83,72,69,76,76
dark_text16: .byte 3,91,81,93
dark_text17: .byte 13,69,88,73,84,32,84,79,32,66,65,83,73,67
light_labels:
    .word 10,9,light_text0
    .word 236,9,light_text1
    .word 8,227,light_text2
light_text0: .byte 16,78,101,111,47,79,83,32,48,46,51,46,49,45,100,101,118
light_text1: .byte 11,87,79,82,75,83,84,65,84,73,79,78
light_text2: .byte 40,65,114,114,111,119,115,47,84,97,98,32,115,101,108,101,99,116,32,32,69,110,116,101,114,32,111,112,101,110,32,32,69,115,99,32,115,104,101,108,108
.include "console.inc"
