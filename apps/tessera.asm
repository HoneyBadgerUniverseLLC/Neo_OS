; SPDX-License-Identifier: MIT
; Copyright (c) 2026 Honey Badger Universe LLC
; Native 16x16 TesseraGrid graphical and console frontend. GPLv3 mailbox adapter is separate.
* = $b000
.enc "none"
app_start:
    cld
    stz neo_fault
    stz rule
    stz wrap
    stz cursor
    stz running
    lda #165
    sta seed
    jsr glider
    stz text_mode
    stz gfx_ready
draw:
    lda text_mode
    bne draw_console
    jsr gfx_draw
    bcc input_key
    inc text_mode
draw_console:
    jsr neo_clear
    lda #<title
    ldx #>title
    jsr puts
    lda generation+1
    jsr hex
    lda generation
    jsr hex
    lda #<pop_label
    ldx #>pop_label
    jsr puts
    jsr population
    lda pop+1
    jsr hex
    lda pop
    jsr hex
    lda #<rule_label
    ldx #>rule_label
    jsr puts
    lda rule
    clc
    adc #$30
    jsr putc
    lda wrap
    clc
    adc #$30
    jsr putc
    lda running
    beq console_paused
    lda #<run_text
    ldx #>run_text
    bra console_run_state
console_paused:
    lda #<pause_text
    ldx #>pause_text
console_run_state:
    jsr puts
    jsr newline
    ldy #0
render:
    lda board,y
    beq dead
    lda #$23
    bra mark
dead:
    lda #$2e
mark:
    cpy cursor
    bne emit
    cmp #$23
    beq live_cursor
    lda #$2b
    bra emit
live_cursor:
    lda #$40
emit:
    jsr putc
    iny
    tya
    and #15
    bne render
    jsr newline
    cpy #0
    bne render
    lda #<help
    ldx #>help
    jsr puts
input_key:
    lda running
    beq input_wait
    jsr neo_poll
    beq advance
    bra dispatch
input_wait:
    jsr neo_get
dispatch:
    cmp #$50
    beq run_toggle
    cmp #$70
    beq run_toggle
    ; Any other key stops automatic evolution before acting.
    stz running
    cmp #27
    beq quit
    cmp #3
    beq quit
    cmp #32
    beq toggle
    ora #$20
    cmp #$71
    beq quit
    cmp #$76
    beq change_view
    cmp #$6e
    beq advance
    cmp #$67
    beq reset
    cmp #$63
    beq empty
    cmp #$72
    beq randomize
    cmp #$68
    beq cycle
    cmp #$74
    beq boundary
    cmp #$77
    beq up
    cmp #$73
    beq down
    cmp #$61
    beq left
    cmp #$64
    beq right
    bra draw
quit:
    jsr neo_clear
    lda #<closed
    ldx #>closed
    jsr puts
    rts
change_view:
    lda text_mode
    eor #1
    sta text_mode
    stz gfx_ready
    jmp draw
toggle:
    ldx cursor
    lda board,x
    eor #1
    sta board,x
    jmp draw
run_toggle:
    lda running
    eor #1
    sta running
    jmp draw
advance:
    jsr step
    jmp draw
reset:
    jsr glider
    jmp draw
empty:
    jsr clear
    jmp draw
randomize:
    jsr clear
    ldx #0
random_loop:
    lda seed
    lsr a
    bcc random_store
    eor #$b8
random_store:
    sta seed
    and #3
    bne random_dead
    lda #1
    bra random_live
random_dead:
    lda #0
random_live:
    sta board,x
    inx
    bne random_loop
    jmp draw
cycle:
    inc rule
    lda rule
    cmp #3
    bcc cycle_done
    stz rule
cycle_done:
    jmp draw
boundary:
    lda wrap
    eor #1
    sta wrap
    jmp draw
up:
    lda cursor
    sec
    sbc #16
    sta cursor
    jmp draw
down:
    lda cursor
    clc
    adc #16
    sta cursor
    jmp draw
left:
    lda cursor
    and #$f0
    sta scratch
    lda cursor
    dec a
    and #15
    ora scratch
    sta cursor
    jmp draw
right:
    lda cursor
    and #$f0
    sta scratch
    lda cursor
    inc a
    and #15
    ora scratch
    sta cursor
    jmp draw
clear:
    ldx #0
clear_loop:
    stz board,x
    stz nextboard,x
    inx
    bne clear_loop
    stz generation
    stz generation+1
    rts
glider:
    jsr clear
    lda #1
    sta board+1
    sta board+18
    sta board+32
    sta board+33
    sta board+34
    rts
population:
    stz pop
    stz pop+1
    ldx #0
population_loop:
    lda board,x
    beq population_next
    inc pop
    bne population_next
    inc pop+1
population_next:
    inx
    bne population_loop
    rts
step:
    stz cell
cell_loop:
    lda cell
    and #15
    sta cx
    lda cell
    lsr a
    lsr a
    lsr a
    lsr a
    sta cy
    stz neighbors
    ldx #0
neighbor_loop:
    lda dx,x
    clc
    adc cx
    cmp #16
    bcc x_valid
    ldy wrap
    beq neighbor_next
    and #15
x_valid:
    sta nx
    lda dy,x
    clc
    adc cy
    cmp #16
    bcc y_valid
    ldy wrap
    beq neighbor_next
    and #15
y_valid:
    asl a
    asl a
    asl a
    asl a
    ora nx
    tay
    lda board,y
    clc
    adc neighbors
    sta neighbors
neighbor_next:
    inx
    cpx #8
    bne neighbor_loop
    ldy cell
    lda rule
    cmp #2
    beq seeds
    lda neighbors
    cmp #3
    beq alive
    lda board,y
    beq birth
    lda neighbors
    cmp #2
    beq alive
    bra died
birth:
    lda rule
    cmp #1
    bne died
    lda neighbors
    cmp #6
    beq alive
    bra died
seeds:
    lda board,y
    bne died
    lda neighbors
    cmp #2
    beq alive
died:
    lda #0
    bra store
alive:
    lda #1
store:
    sta nextboard,y
    inc cell
    bne cell_loop
    ldx #0
copy_board:
    lda nextboard,x
    sta board,x
    inx
    bne copy_board
    inc generation
    bne step_done
    inc generation+1
step_done:
    rts
putc:
    phx
    tax
    jsr neo_putx
    plx
    rts
puts:
    sta $20
    stx $21
    ldy #0
puts_loop:
    lda ($20),y
    beq puts_done
    jsr putc
    iny
    bne puts_loop
puts_done:
    rts
newline:
    lda #13
    jsr putc
    lda #10
    jmp putc
hex:
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    jsr nibble
    pla
    and #15
nibble:
    cmp #10
    bcc digit
    adc #6
digit:
    clc
    adc #$30
    jmp putc
title: .byte 84,101,115,115,101,114,97,71,114,105,100,32,47,32,78,101,111,79,83,32,49,54,120,49,54,32,124,32,71,40,104,101,120,41,32
    .byte 0
pop_label: .byte 32,80,40,104,101,120,41,32
    .byte 0
rule_label: .byte 32,82,117,108,101,47,87,114,97,112,32
    .byte 0
help: .byte 87,65,83,68,32,109,111,118,101,32,83,80,65,67,69,32,101,100,105,116,32,78,32,115,116,101,112,32,71,32,103,108,105,100,101,114,32,67,32,99,108,101,97,114,32,82,32,114,97,110,100,111,109,32,72,32,114,117,108,101,32,84,32,119,114,97,112,32,81,32,113,117,105,116
    .byte 32,86,32,118,105,101,119,32,80,32,114,117,110,47,112,97,117,115,101,13,10,0
run_text: .byte 32,82,85,78,78,73,78,71,0
pause_text: .byte 32,80,65,85,83,69,68,0
running: .byte 0
closed: .byte 84,101,115,115,101,114,97,71,114,105,100,32,99,108,111,115,101,100,46
    .byte 13,10,0
dx: .byte 255,0,1,255,1,255,0,1
dy: .byte 255,255,255,0,0,1,1,1
cursor: .byte 0
rule: .byte 0
wrap: .byte 0
seed: .byte 0
scratch: .byte 0
generation: .word 0
pop: .word 0
cell: .byte 0
cx: .byte 0
cy: .byte 0
nx: .byte 0
neighbors: .byte 0
board: .fill 256,0
nextboard: .fill 256,0
.include "graphics.inc"
.include "console.inc"
