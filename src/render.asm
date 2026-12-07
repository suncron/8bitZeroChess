; Emit exactly the existing eight board rows into the expanded D_FILE.
; All 32 cells per row are written; existing NEWLINEs are retained.
; No ROM calls, no evaluation or rule changes. IY is video-adapter protected.
render_board:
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
    ret
render_piece_codes:
    defb 0,53,51,39,55,54,48,0
