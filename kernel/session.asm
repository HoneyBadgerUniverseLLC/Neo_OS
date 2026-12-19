; Neo/OS RAM-resident bring-up session. Enter via BASIC SYS.
* = $8000
group = $ff00
fn = $ff01
err = $ff02
p0 = $ff04

entry:
    php
    pha
    phx
    phy
    cld
    stz status
.if WITH_APPS
    stz note_count
.endif
.if WITH_DESKTOP
    lda #1
    sta desktop_mode
.endif
    ldy #0
welcome:
    lda banner,y
    beq show_start
    jsr putchar
    bcc welcome_next
    jmp failed
welcome_next:
    iny
    bra welcome
show_start:
.if WITH_APPS
    lda #<help_text
    ldx #>help_text
    jsr puts
    bcc prompt
    jmp failed
.endif
prompt:
.if WITH_DESKTOP
    lda desktop_mode
    beq text_prompt
    jsr $c000
    bcs desktop_fallback
    cmp #$4c
    beq desktop_text
    cmp #$48
    beq desktop_legacy
    cmp #$44
    beq desktop_legacy
    cmp #$49
    beq desktop_legacy
    cmp #$43
    beq desktop_legacy
    jmp dispatch
desktop_legacy:
    stz desktop_mode
    jmp dispatch
desktop_fallback:
    stz desktop_mode
    lda #<desktop_error
    ldx #>desktop_error
    jsr puts
    bcs failed
desktop_text:
    stz desktop_mode
    lda #<help_text
    ldx #>help_text
    jsr puts
    bcs failed
text_prompt:
.endif
    ldy #0
    lda #<prompt_text
    ldx #>prompt_text
    jsr puts
    bcc poll_key
    jmp failed
poll_key:
    lda #2
    ldx #1
    jsr call_api
    bcc key_ok
    jmp failed
key_ok:
    lda p0
    beq poll_key
    cmp #27
    bne not_escape
    jmp leave
not_escape:
    cmp #$61
    bcc dispatch
    cmp #$7b
    bcs dispatch
    and #$df
dispatch:
.if WITH_DESKTOP
    cmp #$42
    bne not_desktop
    lda #1
    sta desktop_mode
    jmp prompt
not_desktop:
.endif
    cmp #$51
    bne not_quit
    jmp leave
not_quit:
    cmp #$48
    beq help
    cmp #$43
    beq clear
    cmp #$44
    beq directory
    cmp #$49
    beq info
.if WITH_APPS
    cmp #$46
    beq files_app
    cmp #$41
    beq calc_app
    cmp #$4e
    beq notes_app
    cmp #$58
    beq diagnostics_app
    cmp #$4d
    beq monitor_app
    cmp #$50
    beq pilot_app
    cmp #$54
    beq tessera_app
.endif
    bra poll_key
.if WITH_APPS
pilot_app:
    ldx #0
    bra launch_app
tessera_app:
    ldx #1
launch_app:
    phx
    ldy #0
save_zp:
    lda $20,y
    pha
    iny
    cpy #10
    bne save_zp
    cpx #0
    bne launch_tessera
    jsr $9000
    bra restore_zp
launch_tessera:
    jsr $b000
restore_zp:
    cld
    ldy #9
restore_loop:
    pla
    sta $20,y
    dey
    bpl restore_loop
    plx
    jmp prompt
.endif
help:
    lda #<help_text
    ldx #>help_text
    jsr puts
    bra result
clear:
    lda #2
    ldx #12
    jsr call_api
    bra result
directory:
    lda #3
    ldx #1
    jsr call_api
    bra result
info:
    lda #1
    ldx #11
    jsr call_api
    bcs result
    lda p0
    sta version
    lda p0+1
    sta version+1
    lda p0+2
    sta version+2
    lda #<info_text
    ldx #>info_text
    jsr puts
    bcs result
    ldy #0
info_loop:
    lda version,y
    jsr hexbyte
    bcs result
    iny
    cpy #3
    beq info_done
    lda #$2e
    jsr putchar
    bcs result
    bra info_loop
info_done:
    lda #13
    jsr putchar
    bcs result
    lda #10
    jsr putchar
result:
    bcc again
    lda #1
    sta status
    lda #<error_text
    ldx #>error_text
    jsr puts
    bcs failed
again:
    jmp prompt
failed:
    lda #$ff
    sta status
leave:
    ply
    plx
    pla
    plp
    rts

; A=group, X=function. Carry set on timeout or API error.
call_api:
    pha
    jsr wait_idle
    pla
    bcs api_exit
    stx fn
    sta group
    jsr wait_idle
    bcs api_exit
    lda err
    beq api_exit
    sec
api_exit:
    rts

putchar:
    pha
    jsr wait_idle
    pla
    bcs char_exit
    sta p0
    phx
    lda #2
    ldx #6
    jsr call_api
    plx
char_exit:
    rts

; Self-modifying pointer stays within our private RAM image.
puts:
    sta read_char+1
    stx read_char+2
    ldy #0
read_char:
    lda $ffff,y
    beq puts_done
    jsr putchar
    bcs puts_done
    iny
    bne read_char
    sec
    rts
puts_done:
    rts

hexbyte:
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    jsr nibble
    bcs hex_error
    pla
    and #15
    bra nibble
hex_error:
    pla
    rts
nibble:
    cmp #10
    bcc digit
    adc #6
digit:
    clc
    adc #$30
    jmp putchar

wait_idle:
    phx
    phy
    ldx #$ff
    ldy #$ff
wait_loop:
    lda group
    beq idle
    dex
    bne wait_loop
    dey
    bne wait_loop
    sec
    bra wait_end
idle:
    clc
wait_end:
    ply
    plx
    rts

banner:
.if WITH_DESKTOP
    .byte 78,101,111,47,79,83,32,48,46,51,46,49,45,100,101,118
.elsif WITH_APPS
    .byte 78,101,111,47,79,83,32,48,46,50,45,100,101,118
.else
    .byte 78,101,111,47,79,83,32,48,46,49,45,100,101,118
.endif
    .byte 13,10,0
prompt_text: .byte 78,69,79,62,32
    .byte 0
help_text: .byte 72,32,72,69,76,80,32,32,67,32,67,76,83,32,32,68,32,68,73,82,32,32,73,32,73,78,70,79,32,32,81,32,81,85,73,84
.if WITH_APPS
    .byte 13, 10, 80, 32, 80, 73, 76, 79, 84, 32, 32, 84, 32, 84, 69, 83, 83, 69, 82, 65, 71, 82, 73, 68, 32, 32, 70, 32, 70, 73, 76, 69, 83, 13, 10, 65, 32, 67, 65, 76, 67, 85, 76, 65, 84, 79, 82, 32, 32, 78, 32, 78, 79, 84, 69, 83, 32, 32, 88, 32, 68, 73, 65, 71, 78, 79, 83, 84, 73, 67, 83, 13, 10, 77, 32, 77, 69, 77, 79, 82, 89
.endif
    .if WITH_DESKTOP
    .byte 32,32,66,32,68,69,83,75,84,79,80
    .endif
    .byte 13,10,0
info_text: .byte 70,87,32,40,72,69,88,41,58,32
    .byte 0
error_text: .byte 83,101,114,118,105,99,101,32,117,110,97,118,97,105,108,97,98,108,101
    .byte 13,10,0
version: .byte 0,0,0
status: .byte 0
.if WITH_DESKTOP
desktop_mode: .byte 0
desktop_error: .byte 71,114,97,112,104,105,99,115,32,117,110,97,118,97,105,108,97,98,108,101,59,32,116,101,120,116,32,115,104,101,108,108,46,13,10,0
.endif
.if WITH_APPS
.include "workstation.inc"
.endif
