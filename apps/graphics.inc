; SPDX-License-Identifier: MIT
; Original TesseraGrid graphical frontend; Morpheus group 5.
; 320x240, 16x16 cells at 12px pitch. Text/shape coordinates in pixels.
; All native state remains private, and the simulation is unmodified.
gfx_draw:
    stz gfx_error
    lda gfx_ready
    bne gfx_update
    jsr neo_clear
    ; hide firmware console cursor while graphical view is active
    jsr neo_idle
    bcs gfx_init_failed
    stz neo_p0
    ldx #19
    jsr neo_call
    bcs gfx_init_failed
    ; fill canvas dark blue
    lda #4
    jsr gfx_colour
    ldx #0
    jsr gfx_box
    ; header, board backing and sidebar black
    lda #8
    jsr gfx_colour
    ldx #8
    jsr gfx_box
    ldx #16
    jsr gfx_box
    ; header, sidebar titles and controls
    lda #7
    jsr gfx_colour
    ldx #0
    jsr gfx_label
    ldx #6
    jsr gfx_label
    ldx #12
    jsr gfx_label
    ldx #18
    jsr gfx_label
    ldx #24
    jsr gfx_label
    ldx #30
    jsr gfx_label
    ldx #36
    jsr gfx_label
    ldx #42
    jsr gfx_label
    ldx #48
    jsr gfx_label
    ldx #54
    jsr gfx_label
    ldx #60
    jsr gfx_label
    ldx #108
    jsr gfx_label
    ; all cells marked dirty
    ldy #0
gfx_invalidate:
    lda #255
    sta gfx_cache,y
    iny
    bne gfx_invalidate
    lda #1
    sta gfx_ready
    bra gfx_update
gfx_init_failed:
    sec
    rts
gfx_update:
    ; update small status box only, leaving static labels in place
    lda #8
    jsr gfx_colour
    ldx #24
    jsr gfx_box
    jsr population
    lda generation+1
    ldx #0
    jsr gfx_hexbyte
    lda generation
    ldx #2
    jsr gfx_hexbyte
    lda pop+1
    ldx #0
    jsr gfx_popbyte
    lda pop
    ldx #2
    jsr gfx_popbyte
    lda #7
    jsr gfx_colour
    ldx #66
    jsr gfx_label
    ldx #72
    jsr gfx_label
    lda rule
    asl a
    sta gfx_tmp
    asl a
    clc
    adc gfx_tmp
    clc
    adc #78
    tax
    jsr gfx_label
    lda wrap
    beq gfx_fixed
    ldx #102
    bra gfx_boundary_label
gfx_fixed:
    ldx #96
gfx_boundary_label:
    jsr gfx_label
    lda running
    beq gfx_paused
    ldx #114
    bra gfx_run_state
gfx_paused:
    ldx #120
gfx_run_state:
    jsr gfx_label
    ; state 0/1=dead/live, 2/3=selected dead/live
    ldy #0
gfx_cells:
    lda board,y
    cpy cursor
    bne gfx_state
    ora #2
gfx_state:
    cmp gfx_cache,y
    beq gfx_next
    sta gfx_cache,y
    tax
    lda gfx_colors,x
    jsr gfx_colour
    ; rectangle interior at (8+12*x,32+12*y), size 10x10
    tya
    and #15
    tax
    lda gfx_x,x
    sta gfx_rect
    clc
    adc #9
    sta gfx_rect+4
    tya
    lsr a
    lsr a
    lsr a
    lsr a
    tax
    lda gfx_y,x
    sta gfx_rect+2
    clc
    adc #9
    sta gfx_rect+6
    jsr neo_idle
    bcc gfx_cell_idle
    jmp gfx_init_failed
gfx_cell_idle:
    ldx #7
gfx_cell_params:
    lda gfx_rect,x
    sta neo_p0,x
    dex
    bpl gfx_cell_params
    ldx #3
    jsr gfx_call
gfx_next:
    iny
    bne gfx_cells
    lda gfx_error
    beq gfx_success
    sec
    rts
gfx_success:
    clc
    rts

; A=color. Fill and text scale 1, no flip. Preserve X/Y.
gfx_colour:
    phx
    pha
    jsr neo_idle
    bcs gfx_color_fail
    stz neo_p0
    pla
    sta neo_p0+1
    lda #1
    sta neo_p0+2
    sta neo_p0+3
    stz neo_p0+4
    ldx #1
    jsr gfx_call
    plx
    rts
gfx_color_fail:
    pla
    plx
    lda #1
    sta gfx_error
    rts
; X = 8-byte rectangle table offset
gfx_box:
    jsr neo_idle
    bcs gfx_fail
    phy
    ldy #0
gfx_box_params:
    lda gfx_boxes,x
    sta neo_p0,y
    inx
    iny
    cpy #8
    bne gfx_box_params
    ply
    ldx #3
    jmp gfx_call
; X = 6-byte text table offset (x,y,string pointer)
gfx_label:
    jsr neo_idle
    bcs gfx_fail
    phy
    ldy #0
gfx_label_params:
    lda gfx_labels,x
    sta neo_p0,y
    inx
    iny
    cpy #6
    bne gfx_label_params
    ply
    ldx #6
    jmp gfx_call
gfx_call:
    jsr neo_idle
    bcs gfx_fail
    stx neo_fn
    lda #5
    sta neo_group
    jsr neo_idle
    bcs gfx_fail
    lda neo_err
    bne gfx_fail
    clc
    rts
gfx_fail:
    lda #1
    sta gfx_error
    sec
    rts

; Hex conversion for status strings, high then low nibble.
gfx_hexbyte:
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    tay
    lda gfx_digits,y
    sta gfx_generation+5,x
    pla
    and #15
    tay
    lda gfx_digits,y
    sta gfx_generation+6,x
    rts
gfx_popbyte:
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    tay
    lda gfx_digits,y
    sta gfx_population+5,x
    pla
    and #15
    tay
    lda gfx_digits,y
    sta gfx_population+6,x
    rts

; Default palette: dark-blue, black, green, yellow, orange, white.
gfx_colors: .byte 4,2,11,3
gfx_x: .byte 8,20,32,44,56,68,80,92,104,116,128,140,152,164,176,188
gfx_y: .byte 32,44,56,68,80,92,104,116,128,140,152,164,176,188,200,212
gfx_boxes:
    .word 0,0,319,239
    .word 4,28,201,225
    .word 205,28,315,225
    .word 209,52,313,110
gfx_labels:
    .word 8,8,gfx_title
    .word 209,35,gfx_status
    .word 209,112,gfx_control
    .word 209,125,gfx_move
    .word 209,137,gfx_edit
    .word 209,149,gfx_step
    .word 209,161,gfx_seed
    .word 209,173,gfx_random
    .word 209,185,gfx_rule
    .word 209,197,gfx_view
    .word 209,209,gfx_quit
    .word 209,53,gfx_generation
    .word 209,65,gfx_population
    .word 209,77,gfx_life
    .word 209,77,gfx_highlife
    .word 209,77,gfx_seeds
    .word 209,91,gfx_fixed_text
    .word 209,91,gfx_wrap_text
    .word 8,230,gfx_legend
    .word 209,100,gfx_running
    .word 209,100,gfx_paused_text
gfx_title: .byte 25
    .byte 84,69,83,83,69,82,65,71,82,73,68,32,32,47,32,32,78,69,79,54,53,48,50,80,67
gfx_status: .byte 12
    .byte 83,84,65,84,85,83,32,40,72,69,88,41
gfx_control: .byte 8
    .byte 67,79,78,84,82,79,76,83
gfx_move: .byte 9
    .byte 87,65,83,68,32,77,79,86,69
gfx_edit: .byte 10
    .byte 83,80,65,67,69,32,69,68,73,84
gfx_step: .byte 12
    .byte 78,32,83,84,69,80,32,80,32,82,85,78
gfx_seed: .byte 8
    .byte 71,32,71,76,73,68,69,82
gfx_random: .byte 16
    .byte 82,32,82,65,78,68,79,77,32,67,32,67,76,69,65,82
gfx_rule: .byte 13
    .byte 72,32,82,85,76,69,32,84,32,87,82,65,80
gfx_view: .byte 11
    .byte 86,32,84,69,88,84,32,86,73,69,87
gfx_quit: .byte 6
    .byte 81,32,81,85,73,84
gfx_generation: .byte 8
    .byte 71,69,78,32,48,48,48,48
gfx_population: .byte 8
    .byte 80,79,80,32,48,48,48,53
gfx_life: .byte 4
    .byte 76,73,70,69
gfx_highlife: .byte 8
    .byte 72,73,71,72,76,73,70,69
gfx_seeds: .byte 5
    .byte 83,69,69,68,83
gfx_fixed_text: .byte 5
    .byte 70,73,88,69,68
gfx_wrap_text: .byte 7
    .byte 87,82,65,80,80,69,68
gfx_legend: .byte 45
    .byte 71,82,69,69,78,32,76,73,86,69,32,32,32,66,76,85,69,32,68,69,65,68,32,32,32,79,82,65,78,71,69,47,89,69,76,76,79,87,32,67,85,82,83,79,82
gfx_running: .byte 7
    .byte 82,85,78,78,73,78,71
gfx_paused_text: .byte 6
    .byte 80,65,85,83,69,68
gfx_digits: .byte 48,49,50,51,52,53,54,55,56,57,65,66,67,68,69,70
gfx_rect: .fill 8,0
gfx_cache: .fill 256,0
gfx_ready: .byte 0
gfx_error: .byte 0
gfx_tmp: .byte 0
text_mode: .byte 0
