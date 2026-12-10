; Continuous standard-ROM display while private native pointers use IY.
; API115..116: atomic ROM continuation word, high byte0 when inactive.
; API43..44: interrupted IY; API45..46: interrupted return PC.
; ROM006F has already saved AF/BC/DE/HL and disabled NMI before JP(IX).
; Each resume completes well inside the ROM's 31/55 blank-line allowance.
video_begin:
    xor a
    ld (API+116),a
    ld a,(API)
    or a
    ret z
    ld a,(0x403B)
    bit 6,a
    ret z
    ld iy,0x4000
    call 0x0207
    ld a,(0x403B)
    bit 7,a
    ret z
    ld (API+115),ix
    ld ix,video_nmi
    ret
video_end:
    ld a,(API+116)
    or a
    ret z
    ; Switch to the live ROM continuation atomically, never disable display.
    ld iy,0x4000
    ld ix,(API+115)
    ld a,1
    or a
    ret
video_nmi:
    ld (API+43),iy
    ld hl,8
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (API+45),de
    ld de,video_resume
    ld (hl),d
    dec hl
    ld (hl),e
    ld iy,0x4000
    ld a,(API+115)
    cp 0x81
    ld hl,(0x400C)
    set 7,h
    ; At this point 179 extra T states have elapsed since the stock
    ; JP(IX) target.  Keep the ULA's 208T line and modulo-eight glyph row
    ; in phase: total extra delay must be 8*208 = 1664, not merely one line.
    jp nz,0x028F
    ld b,113
video_phase_delay:
    djnz video_phase_delay
    nop
    jp 0x0281
video_resume:
    push hl
    push af
    push bc
    push de
    call ponder_capture
    pop de
    pop bc
    ld (API+115),ix
    ld ix,video_nmi
    ld iy,(API+43)
    pop af
    ld hl,(API+45)
    ex (sp),hl
    ret
