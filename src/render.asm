; Same visual board/history/statistics on a compact standard-ROM D_FILE.
; A=0 clear THINKING, 1 show THINKING, 2 show PONDER, 3 clear PONDER.
; Reuse existing row allocations; do not change any D_FILE width or pointer.
render_activity:
    push af
    ld hl,(0x400C)
    ld de,244
    cp 2
    jr nc,render_activity_address
    ld e,180 ; row 9, already allocated for the original blank row
    ld (video_compact),a
render_activity_address:
    add hl,de
    push hl
    ld b,9
    call render_blank
    pop de
    pop af
    or a
    ret z
    cp 3
    ret z
    ld hl,render_thinking_text
    ld bc,8
    dec a
    jr z,render_activity_copy
    ld hl,render_ponder_text
    ld c,6
render_activity_copy:
    ldir
    ret
render_thinking_text:
    defb 57,45,46,51,48,46,51,44 ; THINKING
render_ponder_text:
    defb 53,52,51,41,42,55 ; PONDER
; Fixed row widths are defined by display_layout.py; omitted trailing blanks
; are represented by NEWLINE. Native writes never cross a row's allocation.
render_board:
    ld hl,(0x400C)
    ld de,210
    add hl,de
    ld a,(API+66)
    add a,28
    ld (hl),a
    ld hl,(0x400C)
    ld de,236 ; row13: clear old transient and terminal messages
    add hl,de
    ld b,7
    call render_blank
    inc hl
    ld b,9
    call render_blank
    call render_stats
    call render_side
    call render_human
    ld iy,BOARD+112
    ld hl,(0x400C)
    ld de,28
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
    call render_piece_code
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
    inc hl
    ld de,-24
    add iy,de
    dec c
    jr nz,render_rank
    ; HL is row9 start. The first eleven board rows stay unchanged.
    ld hl,(0x400C)
    ld de,266
    add hl,de
    push hl
    ld c,3
render_moves_row_clear:
    ld b,24
render_moves_clear:
    call render_blank
    inc hl ; retain each NEWLINE
    dec c
    jr nz,render_moves_row_clear
    pop hl
    ld a,(GAME_COUNT)
    or a
    ret z
    push hl
    ld b,a
    ld a,(CS)
    sub b
    cp 2 ; only CS=8,count=6: oldest Black is in a fourth row
    jr nz,render_count_ready
    dec b
render_count_ready:
    ld c,b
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
    ld b,c ; effective displayed count
    ld c,a ; color of oldest displayed halfmove
    ex de,hl ; DE is its fullmove number
    pop hl
    push hl ; current row start
    jr render_move_header
render_move_next:
    ld a,c
    or a
    jr nz,render_move
render_move_header:
    call render_number
    ld (hl),27 ; period
render_move:
    pop hl
    push hl
    push de
    ld de,7 ; fixed White column, zero based
    ld a,c
    or a
    jr z,render_move_column
    ld e,16 ; fixed Black column
render_move_column:
    add hl,de
    pop de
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
    call render_piece_code
    ld (hl),a
render_move_space:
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
    ld bc,25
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
    ld bc,0x041c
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
    cp c ; C=28 until first digit, then a non-digit marker
    jr z,render_digit_next
render_digit_emit:
    ld (de),a
    inc de
    ld c,b ; non-digit marker (1..4): later zero digits must be emitted
render_digit_next:
    inc iy
    inc iy
    djnz render_digit
    ld a,l ; final remainder is the units digit; emit even for zero
    add a,28
    ld (de),a
    inc de
    ex de,hl
    pop iy
    pop de
    pop bc
    ret
render_stats:
    ld hl,(0x400C)
    ld de,341 ; row19, col0 in visually equivalent compact D_FILE
    add hl,de
    push hl
    ld b,18
    call render_blank
    pop hl
    ex de,hl
    ld hl,render_stats_sim
    ld bc,4
    ldir
    ex de,hl
    ld de,(MOVE_STATS)
    call render_number
    ex de,hl
    ld hl,render_stats_depth
    ld c,7 ; render_number preserves BC=0 after LDIR
    ldir
    ex de,hl
    ld a,(MOVE_STATS+2)
    ld e,a
    ld d,0
    jr render_number
render_stats_sim:
    defb 56,46,50,0 ; SIM
render_stats_depth:
    defb 0,41,42,53,57,45,0 ; DEPTH
render_divisors:
    defw 10000,1000,100,10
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
    ld de,198
    add hl,de
    ex de,hl
    ld a,(CS)
    ; Reuse budget scratch after rendering, before the next level_budget reset.
    ; Single BASIC PEEK avoids two live VAL-address calculator operands.
    ld hl,HUMAN
    xor (hl)
    ld (API+114),a
    xor (hl)
    jr render_color
render_human:
    ld hl,(0x400C)
    ld de,254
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
render_piece_code:
    ld e,a
    ld d,0
    push hl
    ld hl,render_piece_codes
    add hl,de
    ld a,(hl)
    pop hl
    ret
render_piece_codes:
    defb 0,53,51,39,55,54,48,0
; Clear only allocated character cells, never NEWLINEs.
render_blank:
    ld (hl),0
    inc hl
    djnz render_blank
    ret
