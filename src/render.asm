; Emit exactly the existing eight board rows into the expanded D_FILE.
; All 32 cells per row are written; existing NEWLINEs are retained.
; No ROM calls, no evaluation or rule changes. IY is video-adapter protected.
render_board:
    call render_side
    call render_human
    ld iy,BOARD+112
    ld hl,(0x400C)
    ld de,34
    add hl,de
    ld c,8
render_rank:
    ld a,c
    add a,28
    ld (hl),a
    inc hl
    ld (hl),0
    inc hl
    ld b,8
render_square:
    ld a,(iy+0)
    and 7
    ld e,a
    ld d,0
    push hl
    ld hl,render_piece_codes
    add hl,de
    ld a,(hl)
    pop hl
    bit 3,(iy+0)
    jr z,render_white
    or 128
render_white:
    ld (hl),a
    inc hl
    ld (hl),0
    inc hl
    inc iy
    djnz render_square
    ld b,14
    xor a
render_padding:
    ld (hl),a
    inc hl
    djnz render_padding
    inc hl
    ld de,-24
    add iy,de
    dec c
    jr nz,render_rank
    ; HL is row9 start. The first eleven board rows stay unchanged.
    ld de,231
    add hl,de
    push hl
    ld c,3
render_moves_row_clear:
    ld b,32
render_moves_clear:
    ld (hl),0
    inc hl
    djnz render_moves_clear
    inc hl ; retain each NEWLINE
    dec c
    jr nz,render_moves_row_clear
    ld a,(GAME_COUNT)
    or a
    jr z,render_empty
    ld b,a
    ld iy,GAME_MOVES-3
    ld hl,(GAME_NUMBER)
    ld a,(CS)
render_move_back:
    ld de,3
    add iy,de
    xor 8
    jr z,render_back_white
    dec hl
render_back_white:
    djnz render_move_back
    ld c,a ; color of oldest retained halfmove
    ex de,hl ; DE is its fullmove number
    pop hl
    push hl ; current row start
    ld a,(GAME_COUNT)
    ld b,a
    jr render_move_header
render_empty:
    pop hl
    ret
render_move_next:
    ld a,c
    or a
    jr nz,render_move
render_move_header:
    call render_number
    ld (hl),27 ; period
    inc hl
    ld a,c
    or a
    jr z,render_move_header_space
    ld (hl),27
    inc hl
    ld (hl),27
    inc hl
render_move_header_space:
    inc hl
render_move:
    push bc
    push de
    ld a,(iy+0)
    call render_coordinate
    ld a,(iy+2)
    rlca
    sbc a,a
    and 39
    add a,22 ; '-'=22; capture adds39 to emit uppercase X=61
    ld (hl),a
    inc hl
    ld a,(iy+1)
    call render_coordinate
    ld a,(iy+2)
    and 7
    jr z,render_move_space
    ld e,a
    ld d,0
    push hl
    ld hl,render_piece_codes
    add hl,de
    ld a,(hl)
    pop hl
    ld (hl),a
    inc hl
render_move_space:
    inc hl
    ld de,-3
    add iy,de
    pop de
    pop bc
    ld a,c
    xor 8
    ld c,a
    jr nz,render_same_row
    inc de
    pop hl
    push bc
    ld bc,33
    add hl,bc
    pop bc
    push hl
render_same_row:
    djnz render_move_next
    pop hl
    ret
; Unsigned decimal DE, no ROM/calculator calls, no recursive stack growth.
render_number:
    push bc
    push de
    push iy
    ex de,hl
    ld iy,render_divisors
    ld b,5
    ld c,28
render_digit:
    push de
    ld e,(iy+0)
    ld d,(iy+1)
    ld a,27
render_digit_subtract:
    inc a
    or a
    sbc hl,de
    jr nc,render_digit_subtract
    add hl,de
    pop de
    cp c ; C=28 until the first printed digit, then zero
    jr nz,render_digit_emit
    ld a,b
    dec a
    jr nz,render_digit_next
    ld a,28
render_digit_emit:
    ld (de),a
    inc de
    ld c,0
render_digit_next:
    inc iy
    inc iy
    djnz render_digit
    ex de,hl
    pop iy
    pop de
    pop bc
    ret
render_divisors:
    defw 10000,1000,100,10,1
render_coordinate:
    ld c,a
    and 7
    add a,38
    ld (hl),a
    inc hl
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 7
    add a,29
    ld (hl),a
    inc hl
    ret
; Called before the zero-move return: HUMAN is independent of GAME_COUNT.
render_side:
    ld hl,(0x400C)
    ld de,331
    add hl,de
    ex de,hl
    ld a,(CS)
    jr render_color
render_human:
    ld hl,(0x400C)
    ld de,496
    add hl,de
    ex de,hl
    ld hl,render_human_text
    ld bc,6
    ldir
    ld a,(HUMAN)
render_color:
    ld hl,render_human_text+6
    or a
    jr z,render_human_color
    ld hl,render_black_text
render_human_color:
    ld bc,5
    ldir
    ret
render_human_text:
    defb 45,58,50,38,51,0
    defb 60,45,46,57,42
render_black_text:
    defb 39,49,38,40,48
render_piece_codes:
    defb 0,53,51,39,55,54,48,0
