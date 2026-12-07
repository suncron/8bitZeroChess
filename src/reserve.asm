; Reserve high RAM and relocate the active ROM CPU stack intact.
; Called from USR in FAST. RAMTOP is first unavailable address.
reserve_stack:
    ld hl,(0x4004)
    ld de,RAMTOP_LIMIT
    or a
    sbc hl,de
    ret z
    ret c
    ex de,hl
    ; Preserve original maskable-interrupt state across the atomic move.
    ld a,i
    jp po,reserve_iff_off
    ld a,1
    jr reserve_iff_saved
reserve_iff_off:
    xor a
reserve_iff_saved:
    ld (API+127),a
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
    ld hl,(0x4004)
    push ix
    pop de
    or a
    sbc hl,de
    ld b,h
    ld c,l
    push ix
    pop hl
    ld iy,0
    add iy,sp
    push iy
    pop de
    ldir
    ld hl,RAMTOP_LIMIT
    ld (0x4004),hl
    ld a,(API+127)
    or a
    ret z
    ei
    ret
