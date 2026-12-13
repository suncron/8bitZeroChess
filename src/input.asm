; CMD9: ROM B$ frontend. API117 action:0 commit,1 AUTO,2 STOP,3 X,
; 4 refresh/pause,5 illegal. API118 transient prior terminal result.
; All input features retained; ROM variable order/pointers are not fixed.
input_move:
    call input_begin
    ld hl,(0x4010) ; VARS
    jr input_find
input_begin:
    call book_mix
    xor a
    ld (0x6d0f),a
    ld l,a ; clear action, packed with prior status below
    ld a,(0x6d01)
    cp 4
    jr c,input_terminal_save
    xor a
input_terminal_save:
    ld h,a
    ld (0x6d75),hl
    ld (0x6d01),a
    ret
input_find:
    ld a,(hl)
    cp 0x47 ; ZX81 string B$: type2 + character B low5
    jr z,input_found
    cp 128 ; end of variables
    jp z,input_illegal
    and 224
    inc hl
    cp 96 ; single-letter numeric: five float bytes
    jr z,input_number
    cp 224 ; FOR variable: five float + five limit + five step + two line
    jr z,input_for
    cp 160 ; multi-letter number: variable-length name, then float
    jr z,input_longname
    ; String or numeric/string array: two-byte payload length.
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    add hl,de
    jr input_find
input_number:
    ld e,5
    jr input_skip
input_for:
    ld e,17
input_skip:
    ld d,0
    add hl,de
    jr input_find
input_longname:
    bit 7,(hl)
    inc hl
    jr z,input_longname
    jr input_number
input_found:
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
input_text_loaded:
    ld a,d
    or a
    jp nz,input_illegal
    ld a,e
    or a
    jp z,input_auto
    cp 1
    jp z,input_control
    ld a,(0x6d76)
    or a
    jp nz,input_pause
    ld a,e
    cp 4
    jp c,input_illegal
    jr nz,input_move_text
    ; AUTO is also accepted explicitly, in addition to an empty input.
    push hl
    ld de,input_auto_text
    ld b,4
input_auto_compare:
    ld a,(de)
    cp (hl)
    jr nz,input_not_auto
    inc hl
    inc de
    djnz input_auto_compare
    pop hl
    jp input_auto
input_not_auto:
    pop hl
    ld e,4
input_move_text:
    ld a,(hl)
    cp 41 ; D, but D2D4 is a coordinate, DD2D4 announced claim
    jr nz,input_length
    inc hl
    ld a,(hl)
    dec hl
    sub 38
    cp 8
    jr nc,input_length
    inc hl
    dec e
    ld a,1
    ld (0x6d0f),a
input_length:
    ld a,e
    cp 4
    jr z,input_coordinates
    cp 5
    jp nz,input_illegal
input_coordinates:
    push de ; remaining length
    ld de,CF
    ld b,2
input_square:
    ld a,(hl)
    sub 38
    cp 8
    jr nc,input_bad_pop
    ld c,a
    inc hl
    ld a,(hl)
    sub 29
    cp 8
    jr nc,input_bad_pop
    rlca
    rlca
    rlca
    rlca
    or c
    ld (de),a
    inc de
    inc hl
    djnz input_square
    pop de
    ld a,e
    cp 5
    jr z,input_promotion
    ; Default queen only for a pawn arriving on the last rank.
    xor a
    ld (CP),a
    ld hl,CF
    ld l,(hl)
    set 7,l
    ld a,(hl)
    and 7
    cp 1
    jr nz,input_commit
    ld a,(CT)
    and 0x70
    jr z,input_queen
    cp 0x70
    jr nz,input_commit
input_queen:
    ld a,5
    jr input_try
input_promotion:
    ld a,(hl)
    ld hl,input_promotions
    ld bc,0x0402
input_promo_loop:
    cp (hl)
    jr z,input_promo_found
    inc hl
    inc c
    djnz input_promo_loop
    jp input_illegal
input_promo_found:
    ld a,c
input_try:
    ld (CP),a
input_commit:
    call core_try
    ld a,(0x6d01)
    cp 4
    jp z,input_bad_action
    ret
input_bad_pop:
    pop de
    jr input_illegal
input_promotions:
    defb 51,39,55,54 ; N B R Q
input_auto_text:
    defb 38,58,57,52 ; AUTO
input_control:
    ld a,(hl)
    cp 56 ; S
    jr nz,input_not_stop
    call release_stack
    ld a,2
    jr input_action
input_not_stop:
    cp 53 ; P: optional ponder toggle also available after terminal
    jr z,input_ponder
    cp 61 ; X
    jr z,input_switch
    cp 58 ; U
    jr z,input_undo
    ld a,(0x6d76)
    or a
    jr nz,input_pause
    ld a,(hl)
    cp 41 ; D
    jr z,input_claim
    sub 29
    cp 9
    jr nc,input_illegal
    inc a
    ld (0x6d42),a
    jr input_pause
input_ponder:
    ld a,(p_enabled)
    xor 1
    ld (p_enabled),a
    jr input_pause
input_switch:
    ld a,(HUMAN)
    xor 8
    ld (HUMAN),a
    call tree_invalidate
    ld a,3
    jr input_action
input_undo:
    call core_game_undo
    jr input_refresh
input_claim:
    call core_claim
input_refresh:
    ld a,(0x6d01)
    cp 4
    jr z,input_illegal
input_pause:
    ld a,4
input_action:
    ld (0x6d75),a
    ret
input_auto:
    ld a,(0x6d76)
    or a
    jr nz,input_pause
    ; Explicit AUTO owns the old side as computer BEFORE root adjudication.
    ; After its single commit the new side is already assigned to the human.
    ld a,(CS)
    xor 8
    ld (HUMAN),a
    call tree_invalidate
    ld a,1
    jr input_action
input_illegal:
    call core_illegal
    ld a,(0x6d76)
    or a
    jr z,input_bad_action
    ld (0x6d01),a ; a rejected terminal U must not reopen a finished game
input_bad_action:
    ld a,5
    jr input_action
input_best_commit:
    xor a
    ld (API+119),a
    ld a,(0x6d12)
    cp 255
    jp z,core_claim
    call book_choose
input_selected_commit:
    ld hl,0x6d12
    ld de,CF
    ld bc,3
    ldir
    jp input_commit