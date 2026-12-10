; Continuous standard-ROM display while private native pointers use IY.
; API115..116: atomic ROM continuation word, high byte0 when inactive.
; API43..44: interrupted IY; API45..46: interrupted return PC.
; ROM006F has already saved AF/BC/DE/HL and disabled NMI before JP(IX).
; Each resume completes well inside the ROM's 31/55 blank-line allowance.
video_compact: EQU API+125 ; foreground activity request only
video_begin:
    xor a
    ld (API+116),a
    ld (video_compact),a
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
    or 1 ; only NZ matters; the trampoline restores AF itself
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
    cp 0x8F
    ld hl,(0x400C)
    set 7,h
    jp z,0x028F
    cp 0x81
    jp nz,video_bridge
    ; Match the original native full-display setup cycle for cycle:
    ; compared with its 113 count and NOP, replace 3*13+4 T with
    ; CP + JP + LD A,R + LD A,(nn) + OR A = 43 T. The common
    ; tail retains the original 1664T alignment to both ULA phases.
    ld a,r
    ld a,(video_compact)
    or a
    ld b,110
video_phase_delay:
    djnz video_phase_delay
    jp z,0x0281
    ; Both paths reach DISPLAY-5 at the exact same T-state, with the
    ; entire top border retained. Only the ROM INT row count differs.
    ld a,r
    ld bc,0x0B01
    ld a,0xF5
    call 0x02B5
    dec hl
    ; The 112 lines omitted from the live raster go after the board.
    ; The original NMI counter is signed, so use a separate border
    ; continuation before the regular bottom margin (31 or 55 lines).
    ld ix,video_bridge
    ; The extra ROM NMI/HALT handoff consumes the remaining lines.
    ld a,-110
    jp 0x02A1
video_bridge:
    ; Also a valid direct JP(IX) target if USR has already returned.
    ld ix,0x028F
    ld a,(iy+0x28)
    neg
    inc a
    jp 0x02A1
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
