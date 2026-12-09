; Compact before reserving; release stopped editor workspace before ROM CLS.
reserve_stack:
    ld hl,(0x4004)
    ld de,RAMTOP_LIMIT
    or a
    sbc hl,de
    ret z
    ret c
    call restart_display
    xor a
    ld (API),a
    ld de,RAMTOP_LIMIT
    jr relocate_stack
release_stack:
    ; S has no active search. Stage current428-byte display in dead TREE
    ; before releasing ROM workspace. RUN will initialize a fresh tree.
    ld hl,(0x400C)
    ld de,TREE
    ld bc,428
restart_save_display:
    ldir
restart_saved:
    ; Quiesce NMIs, retaining requested SLOW. STOP ERROR-3 restores display.
    ld iy,0x4000
    call 0x02E7
    ld de,0x8000
relocate_stack:
    ; Signed delta oldtop-newtop. Stack ranges are disjoint.
    ld hl,(0x4004)
    ld b,h
    ld c,l
    or a
    sbc hl,de
    ex de,hl
    ld a,i
    push af
    di
    ld hl,(0x4002)
    or a
    sbc hl,de
    ld (0x4002),hl
    ld hl,0
    add hl,sp
    push hl
    pop ix
    or a
    sbc hl,de
    ld sp,hl
    ; Hold destination SP temporarily; LDIR's final DE is exactly new RAMTOP.
    ex de,hl
    push de
    ld h,b
    ld l,c
    push ix
    pop de
    or a
    sbc hl,de
    ld b,h
    ld c,l
    pop de
    push ix
    pop hl
    ldir
    ld (0x4004),de
    pop af
    jp po,reserve_return
    ei
reserve_return:
    ret
restart_display:
    ld hl,(0x4010)
    ld de,(0x400C)
    or a
    sbc hl,de
    dec h
    ret z
    ; Reclaim expanded display BEFORE lowering SP or initializing workspace.
    ld hl,(0x400C)
    ld (hl),118
    inc hl
    ld de,restart_widths
    ld c,24
restart_row:
    ld a,(de)
    inc de
    ld b,a
    or a
    jr z,restart_newline
restart_blank:
    call render_blank
restart_newline:
    ld (hl),118
    inc hl
    dec c
    jr nz,restart_row
    ex de,hl
    ld hl,(0x4010)
    call 0x0A5D
    ; The ROM-expanded display has now been reclaimed, still on upper stack.
    ; Restore exact glyphs/inverse bits; core_init/render overwrite old game.
    ld hl,TREE
    ld de,(0x400C)
    ld bc,428
restart_restore_display:
    ldir
restart_restored:
    ret
restart_widths:
    defb 26,18,18,18,18,18,18,18,18,17,5,8,22,7,9,11,24,24,24,18,0,0,32,32
