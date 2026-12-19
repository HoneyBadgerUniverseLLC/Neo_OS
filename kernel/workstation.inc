; SPDX-License-Identifier: GPL-3.0-only
; Original Neo/OS workstation utilities. Private RAM only.
tool_key:
    lda #2
    ldx #1
    jsr call_api
    bcs tool_key_done
    lda p0
    beq tool_key
    clc
tool_key_done:
    rts
tool_upper:
    cmp #$61
    bcc tool_upper_done
    cmp #$7b
    bcs tool_upper_done
    and #$df
tool_upper_done:
    rts
tool_newline:
    lda #13
    jsr putchar
    bcs tool_nl_done
    lda #10
    jmp putchar
tool_nl_done:
    rts
; input line, length-prefixed, max 48 ASCII characters. Carry on cancel/overflow.
tool_line:
    stz line_len
    stz line_overflow
tool_line_loop:
    jsr tool_key
    bcs tool_line_fail
    cmp #27
    beq tool_line_fail
    cmp #3
    beq tool_line_fail
    cmp #13
    beq tool_line_end
    cmp #8
    beq tool_backspace
    cmp #127
    beq tool_backspace
    cmp #32
    bcc tool_line_loop
    cmp #127
    bcs tool_line_loop
    ldx line_len
    cpx #48
    bcc tool_line_store
    lda #1
    sta line_overflow
    bra tool_line_loop
tool_line_store:
    sta line_buf,x
    inc line_len
    jsr putchar
    bcc tool_line_loop
    bra tool_line_fail
tool_backspace:
    lda line_len
    beq tool_line_loop
    dec line_len
    lda #8
    jsr putchar
    bcs tool_line_fail
    lda #32
    jsr putchar
    bcs tool_line_fail
    lda #8
    jsr putchar
    bcc tool_line_loop
tool_line_fail:
    sec
    rts
tool_line_end:
    jsr tool_newline
    bcs tool_line_fail
    lda line_overflow
    bne tool_line_fail
    clc
    rts
tool_return:
    jmp prompt
tool_error:
    lda #<error_text
    ldx #>error_text
    jmp puts

files_app:
    lda #<files_menu
    ldx #>files_menu
    jsr puts
    bcs tool_return
files_loop:
    jsr tool_key
    bcs tool_return
    jsr tool_upper
    cmp #27
    beq tool_return
    cmp #$51
    beq tool_return
    cmp #$44
    beq files_dir
    cmp #$4a
    beq files_cd
    cmp #$53
    beq files_stat
    cmp #$56
    beq files_view
    bra files_loop
files_dir:
    lda #3
    ldx #1
    jsr call_api
    bra files_result
files_cd:
    lda #<path_prompt
    ldx #>path_prompt
    jsr puts
    bcs tool_return
    jsr tool_filename
    bcs files_app
    ldx #15
    jsr files_named
    bra files_result
files_stat:
    jsr file_prompt
    bcs files_app
    ldx #16
    jsr files_named
    bcs files_result
    ldx #4
files_save_stat:
    lda p0,x
    sta stat_data,x
    dex
    bpl files_save_stat
    lda #<size_msg
    ldx #>size_msg
    jsr puts
    bcs tool_return
    ldy #3
files_size_print:
    lda stat_data,y
    jsr hexbyte
    bcs tool_return
    dey
    bpl files_size_print
    lda #<attr_msg
    ldx #>attr_msg
    jsr puts
    bcs tool_return
    lda stat_data+4
    jsr hexbyte
    bcs tool_return
    jsr tool_newline
files_result:
    bcc files_app
    jsr tool_error
    bcc files_app
    jmp prompt
file_prompt:
    lda #<name_prompt
    ldx #>name_prompt
    jsr puts
    bcs file_prompt_done
tool_filename:
    jsr tool_line
    bcs file_prompt_done
    lda line_len
    bne file_prompt_done
    sec
file_prompt_done:
    rts
files_named:
    jsr wait_idle
    bcs files_named_done
    lda #<line_len
    sta p0
    lda #>line_len
    sta p0+1
    lda #3
    jsr call_api
files_named_done:
    rts
; Read only channel 7, bounded 128-byte preview; never close someone else's handle.
files_view:
    jsr file_prompt
    bcs files_app
    jsr wait_idle
    bcs files_result
    lda #7
    sta p0
    ; filename is length byte followed by input bytes
    lda #<line_len
    sta p0+1
    lda #>line_len
    sta p0+2
    stz p0+3
    lda #3
    ldx #4
    jsr call_api
    bcs files_result
    stz read_ok
    stz read_count
    jsr wait_idle
    bcs preview_close
    lda #7
    sta p0
    lda #<preview
    sta p0+1
    lda #>preview
    sta p0+2
    lda #128
    sta p0+3
    stz p0+4
    lda #3
    ldx #8
    jsr call_api
    bcc preview_check
    lda group
    bne preview_close
    lda err
    cmp #2
    bne preview_close
    ; EOF is valid only with zero returned length.
    lda p0+3
    ora p0+4
    bne preview_close
preview_check:
    lda p0+4
    bne preview_close
    lda p0+3
    cmp #129
    bcs preview_close
    sta read_count
    inc read_ok
preview_close:
    jsr wait_idle
    bcs files_result
    lda #7
    sta p0
    lda #3
    ldx #5
    jsr call_api
    bcs files_result
    lda read_ok
    beq preview_error
    lda #<preview_msg
    ldx #>preview_msg
    jsr puts
    bcs tool_return
    ldy #0
preview_loop:
    cpy read_count
    beq preview_done
    lda preview,y
    cmp #13
    beq preview_emit
    cmp #10
    beq preview_emit
    cmp #32
    bcc preview_dot
    cmp #127
    bcc preview_emit
preview_dot:
    lda #46
preview_emit:
    jsr putchar
    bcs tool_return
    iny
    bra preview_loop
preview_done:
    jsr tool_newline
    jmp files_result
preview_error:
    sec
    jmp files_result

; Hex programmer calculator, 16-bit modular arithmetic.
calc_app:
    lda #<calc_msg
    ldx #>calc_msg
    jsr puts
    bcs tool_return
    jsr tool_line
    bcs tool_return
    lda line_len
    beq tool_return
    ldy #0
    jsr calc_parse
    bcs calc_bad
    lda calc_value
    sta calc_left
    lda calc_value+1
    sta calc_left+1
    cpy line_len
    beq calc_bad
    lda line_buf,y
    sta calc_op
    iny
    jsr calc_parse
    bcs calc_bad
    cpy line_len
    bne calc_bad
    lda calc_op
    cmp #43
    beq calc_add
    cmp #45
    beq calc_sub
    cmp #38
    beq calc_and
    cmp #124
    beq calc_or
    cmp #94
    beq calc_xor
    cmp #42
    beq calc_mul
    bra calc_bad
calc_add:
    clc
    lda calc_left
    adc calc_value
    sta calc_left
    lda calc_left+1
    adc calc_value+1
    bra calc_high
calc_sub:
    sec
    lda calc_left
    sbc calc_value
    sta calc_left
    lda calc_left+1
    sbc calc_value+1
    bra calc_high
calc_and:
    lda calc_left
    and calc_value
    sta calc_left
    lda calc_left+1
    and calc_value+1
    bra calc_high
calc_or:
    lda calc_left
    ora calc_value
    sta calc_left
    lda calc_left+1
    ora calc_value+1
    bra calc_high
calc_xor:
    lda calc_left
    eor calc_value
    sta calc_left
    lda calc_left+1
    eor calc_value+1
    bra calc_high
calc_mul:
    stz calc_product
    stz calc_product+1
    ldx #16
calc_mul_loop:
    lsr calc_value+1
    ror calc_value
    bcc calc_mul_shift
    clc
    lda calc_product
    adc calc_left
    sta calc_product
    lda calc_product+1
    adc calc_left+1
    sta calc_product+1
calc_mul_shift:
    asl calc_left
    rol calc_left+1
    dex
    bne calc_mul_loop
    lda calc_product
    sta calc_left
    lda calc_product+1
calc_high:
    sta calc_left+1
    lda #<calc_result
    ldx #>calc_result
    jsr puts
    bcs tool_return
    lda calc_left+1
    jsr hexbyte
    bcs tool_return
    lda calc_left
    jsr hexbyte
    bcs tool_return
    jsr tool_newline
    jmp calc_app
calc_bad:
    lda #<calc_invalid
    ldx #>calc_invalid
    jsr puts
    bcc calc_app
    jmp prompt
calc_parse:
    stz calc_value
    stz calc_value+1
    stz calc_digits
calc_parse_loop:
    cpy line_len
    beq calc_parse_end
    lda line_buf,y
    cmp #48
    bcc calc_parse_end
    cmp #58
    bcc calc_decimal
    and #$df
    cmp #65
    bcc calc_parse_end
    cmp #71
    bcs calc_parse_end
    sec
    sbc #55
    bra calc_nibble
calc_decimal:
    sec
    sbc #48
calc_nibble:
    inc calc_digits
    ldx calc_digits
    cpx #5
    bcs calc_parse_fail
    ldx #4
calc_shift:
    asl calc_value
    rol calc_value+1
    dex
    bne calc_shift
    ora calc_value
    sta calc_value
    iny
    bra calc_parse_loop
calc_parse_end:
    lda calc_digits
    beq calc_parse_fail
    clc
    rts
calc_parse_fail:
    sec
    rts

; Sixteen 48-character lines retained only for this shell session.
notes_app:
    lda #<notes_menu
    ldx #>notes_menu
    jsr puts
    bcs tool_return
notes_loop:
    jsr tool_key
    bcs tool_return
    jsr tool_upper
    cmp #27
    beq tool_return
    cmp #$51
    beq tool_return
    cmp #$41
    beq notes_add
    cmp #$4c
    beq notes_list
    cmp #$44
    bne notes_loop
    lda note_count
    beq notes_app
    dec note_count
    bra notes_app
notes_add:
    ldx note_count
    cpx #16
    bcc notes_room
    lda #<notes_full
    ldx #>notes_full
    jsr puts
    jmp notes_app
notes_room:
    lda #<notes_prompt
    ldx #>notes_prompt
    jsr puts
    bcs tool_return
    jsr tool_line
    bcs notes_app
    lda line_len
    beq notes_app
    ldx note_count
    lda note_lo,x
    sta notes_store+1
    lda note_hi,x
    sta notes_store+2
    ldy #0
notes_copy:
    lda line_len,y
notes_store:
    sta $ffff,y
    iny
    cpy #49
    bne notes_copy
    inc note_count
    jmp notes_app
notes_list:
    stz note_index
notes_list_next:
    ldx note_index
    cpx note_count
    beq notes_app
    lda note_lo,x
    sta notes_length_read+1
    sta notes_read+1
    lda note_hi,x
    sta notes_length_read+2
    sta notes_read+2
notes_length_read:
    lda $ffff
    sta note_remaining
    ldy #1
notes_emit:
    lda note_remaining
    beq notes_line_end
notes_read:
    lda $ffff,y
    jsr putchar
    bcs tool_return
    iny
    dec note_remaining
    bra notes_emit
notes_line_end:
    jsr tool_newline
    bcs tool_return
    inc note_index
    bra notes_list_next

; Read-only 16-byte monitor confined to the RAM reserved by CLEAR $8000.
monitor_app:
    lda #<monitor_msg
    ldx #>monitor_msg
    jsr puts
    bcs tool_return
    jsr tool_line
    bcs tool_return
    lda line_len
    beq tool_return
    cmp #4
    bne monitor_bad
    ldy #0
    jsr calc_parse
    bcs monitor_bad
    cpy #4
    bne monitor_bad
    lda calc_value+1
    cmp #$80
    bcc monitor_bad
    cmp #$c0
    bcs monitor_bad
    cmp #$bf
    bne monitor_addr
    lda calc_value
    cmp #$f1
    bcs monitor_bad
monitor_addr:
    lda calc_value
    sta monitor_peek+1
    lda calc_value+1
    sta monitor_peek+2
    jsr hexbyte
    bcs tool_return
    lda calc_value
    jsr hexbyte
    bcs tool_return
    lda #58
    jsr putchar
    bcs tool_return
    ldy #0
monitor_loop:
    lda #32
    jsr putchar
    bcs tool_return
monitor_peek:
    lda $ffff,y
    jsr hexbyte
    bcs tool_return
    iny
    cpy #16
    bne monitor_loop
    jsr tool_newline
    jmp monitor_app
monitor_bad:
    lda #<monitor_invalid
    ldx #>monitor_invalid
    jsr puts
    bcc monitor_app
    jmp prompt
diagnostics_app:
    lda #<diag_msg
    ldx #>diag_msg
    jsr puts
    bcs tool_return
    lda #1
    ldx #1
    jsr call_api
    bcs diag_fail
    ldx #3
diag_copy:
    lda p0,x
    sta stat_data,x
    dex
    bpl diag_copy
    ldy #3
diag_print:
    lda stat_data,y
    jsr hexbyte
    bcs tool_return
    dey
    bpl diag_print
    jsr tool_newline
    bcs tool_return
    lda #2
    ldx #9
    jsr call_api
    bcs diag_fail
    lda p0
    sta stat_data
    lda p0+1
    sta stat_data+1
    lda #<screen_msg
    ldx #>screen_msg
    jsr puts
    bcs tool_return
    lda stat_data+1
    jsr hexbyte
    bcs tool_return
    lda #$78
    jsr putchar
    bcs tool_return
    lda stat_data
    jsr hexbyte
    bcs tool_return
    jsr tool_newline
    bcs tool_return
    ; only test the dedicated scratch buffer, never arbitrary memory
    ldx #31
diag_fill:
    txa
    eor #$aa
    sta ram_scratch,x
    dex
    bpl diag_fill
    ldx #31
diag_verify:
    txa
    eor #$aa
    cmp ram_scratch,x
    bne diag_fail
    eor #$ff
    sta ram_scratch,x
    dex
    bpl diag_verify
    ldx #31
diag_verify2:
    txa
    eor #$55
    cmp ram_scratch,x
    bne diag_fail
    dex
    bpl diag_verify2
    lda #<diag_pass
    ldx #>diag_pass
    jsr puts
.if WITH_DESKTOP
    bra diag_return
.else
    jmp prompt
.endif
diag_fail:
    lda #<diag_error
    ldx #>diag_error
    jsr puts
.if WITH_DESKTOP
diag_return:
    bcs tool_return
    lda desktop_mode
    beq tool_return
    lda #<diag_wait_msg
    ldx #>diag_wait_msg
    jsr puts
    bcs tool_return
    jsr tool_key
.endif
    jmp prompt
line_len: .byte 0
line_buf: .fill 48,0
line_overflow: .byte 0
stat_data: .fill 5,0
preview: .fill 128,0
read_ok: .byte 0
read_count: .byte 0
calc_value: .word 0
calc_left: .word 0
calc_product: .word 0
calc_op: .byte 0
calc_digits: .byte 0
note_count: .byte 0
note_index: .byte 0
note_remaining: .byte 0
note_lo: .byte <(note_data+0),<(note_data+49),<(note_data+98),<(note_data+147),<(note_data+196),<(note_data+245),<(note_data+294),<(note_data+343),<(note_data+392),<(note_data+441),<(note_data+490),<(note_data+539),<(note_data+588),<(note_data+637),<(note_data+686),<(note_data+735)
note_hi: .byte >(note_data+0),>(note_data+49),>(note_data+98),>(note_data+147),>(note_data+196),>(note_data+245),>(note_data+294),>(note_data+343),>(note_data+392),>(note_data+441),>(note_data+490),>(note_data+539),>(note_data+588),>(note_data+637),>(note_data+686),>(note_data+735)
note_data: .fill 784,0
ram_scratch: .fill 32,0
files_menu: .byte 13,10,70,73,76,69,83,32,40,114,101,97,100,32,111,110,108,121,41,13,10,68,32,76,105,115,116,32,32,74,32,67,104,97,110,103,101,32,102,111,108,100,101,114,32,32,83,32,83,116,97,116,13,10,86,32,80,114,101,118,105,101,119,32,40,49,50,56,32,98,121,116,101,115,41,32,32,81,32,66,97,99,107,13,10,70,73,76,69,62,32,0
path_prompt: .byte 13,10,70,111,108,100,101,114,32,112,97,116,104,58,32,0
name_prompt: .byte 13,10,70,105,108,101,110,97,109,101,58,32,0
size_msg: .byte 83,105,122,101,32,40,104,101,120,41,58,32,36,0
attr_msg: .byte 32,32,65,116,116,114,58,32,36,0
preview_msg: .byte 13,10,70,105,114,115,116,32,49,50,56,32,98,121,116,101,115,32,40,116,101,120,116,32,112,114,101,118,105,101,119,41,58,13,10,0
calc_msg: .byte 13,10,72,69,88,32,67,65,76,67,32,40,49,54,45,98,105,116,32,119,114,97,112,41,13,10,49,45,52,32,100,105,103,105,116,115,32,101,97,99,104,59,32,43,32,45,32,42,32,38,32,124,32,94,13,10,69,120,97,109,112,108,101,58,32,70,70,43,49,48,32,32,32,69,110,116,101,114,32,98,108,97,110,107,32,116,111,32,113,117,105,116,13,10,67,65,76,67,62,32,0
calc_result: .byte 61,32,36,0
calc_invalid: .byte 73,110,118,97,108,105,100,32,101,120,112,114,101,115,115,105,111,110,46,13,10,0
notes_menu: .byte 13,10,78,79,84,69,83,32,40,82,65,77,44,32,49,54,32,120,32,52,56,32,99,104,97,114,115,41,13,10,65,32,65,100,100,32,32,76,32,76,105,115,116,32,32,68,32,68,114,111,112,32,108,97,115,116,32,32,81,32,66,97,99,107,13,10,78,79,84,69,62,32,0
notes_full: .byte 78,111,116,101,115,32,102,117,108,108,46,13,10,0
notes_prompt: .byte 13,10,84,101,120,116,58,32,0
diag_msg: .byte 13,10,83,89,83,84,69,77,32,67,72,69,67,75,13,10,84,105,109,101,114,32,40,104,101,120,32,116,105,99,107,115,41,58,32,36,0
screen_msg: .byte 67,111,110,115,111,108,101,32,99,111,108,117,109,110,115,32,120,32,114,111,119,115,32,40,104,101,120,41,58,32,0
diag_pass: .byte 80,114,105,118,97,116,101,32,115,99,114,97,116,99,104,32,82,65,77,58,32,80,65,83,83,13,10,0
diag_error: .byte 83,121,115,116,101,109,32,99,104,101,99,107,32,102,97,105,108,101,100,32,111,114,32,115,101,114,118,105,99,101,32,117,110,97,118,97,105,108,97,98,108,101,46,13,10,0
monitor_msg: .byte 13,10,77,69,77,79,82,89,32,40,114,101,97,100,32,111,110,108,121,41,13,10,49,54,32,98,121,116,101,115,32,102,114,111,109,32,56,48,48,48,45,66,70,70,48,59,32,98,108,97,110,107,32,113,117,105,116,115,13,10,65,68,68,82,62,32,0
monitor_invalid: .byte 65,100,100,114,101,115,115,32,111,117,116,115,105,100,101,32,114,101,115,101,114,118,101,100,32,82,65,77,32,111,114,32,105,110,118,97,108,105,100,46,13,10,0

.if WITH_DESKTOP
diag_wait_msg: .byte 80,114,101,115,115,32,97,110,121,32,107,101,121,32,116,111,32,114,101,116,117,114,110,32,116,111,32,100,101,115,107,116,111,112,46,13,10,0
.endif
