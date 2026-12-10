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
    ; FAST at RUN: ROM RECLAIM-1 needs the destination (DE) and
    ; current VARS (HL), not pre-cleared display contents. Directly
    ; compute the compact end from the D_FILE still in DE; the staged
    ; 428-byte display below restores ALL retained bytes before resume.
    ld hl,428
    add hl,de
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
