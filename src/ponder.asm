; Optional real search on the human-to-move root. API90..103 ONLY.
; core_init clears this range: OFF at each new game. No private upper-RAM use.
p_enabled: EQU API+90
p_active: EQU API+91
p_count: EQU API+92
p_previous: EQU API+93
p_done: EQU API+95
p_text: EQU API+96 ; eight decoded ZX81 bytes; newline is not stored
; CMD12 -> API117=6 requests ordinary ROM INPUT, otherwise CMD9 action.
ponder_input:
    ld a,6
    ld (API+117),a
    ld a,(p_enabled)
    or a
    ret z
    ld a,(API+1)
    or a
    ret nz
    ld a,(CS)
    ld hl,HUMAN
    cp (hl)
    ret nz ; U-paused computer turn is never searched or committed
    xor a
    ld (p_count),a
    ld (p_done),a
    ld hl,(0x4025) ; ROM LAST_K, including shift state
    ld (p_previous),hl
    ld a,1
    ld (p_active),a
    ld a,2
    call render_activity
ponder_work:
    ld a,255
    ld (API+16),a
    ld (API+71),a
    call mcts_search ; genuine search, NO commit/book/timer dispatch
    ld a,(p_count)
    ld hl,p_done
    or (hl)
    jr z,ponder_work ; cap is a bounded CALL, not synthetic elapsed work
    ld a,3
    call render_activity ; safe restored search return; acquisition continues
ponder_edit:
    ; Genuine input wait after first key; NMIs continue collecting releases,
    ; subsequent keys and Enter even while the preceding simulation unwinds.
    ld a,(p_done)
    or a
    jr z,ponder_edit
    xor a
    ld (p_active),a
    call input_begin
    ld a,(p_count)
    ld e,a
    ld d,0
    ld hl,p_text
    jp input_text_loaded
; Called ONLY at restored s_simdone before timer_poll. Z means stop.
; Inactive always NZ, preserving the original timer/fixed-budget path.
ponder_poll:
    ld a,(p_active)
    or a
    jr z,ponder_continue
    ld a,(p_count)
    ld hl,p_done
    or (hl)
    jr z,ponder_continue
    xor a
    ret
ponder_continue:
    ld a,1
    or a
    ret
; Called once per native-video resume, with AF/BC/DE/HL saved by caller.
; IX/IY untouched. ROM already scanned the keyboard for this frame.
ponder_capture:
    ld a,(p_active)
    or a
    ret z
    ld a,(p_done)
    or a
    ret nz
    ld hl,(0x4025)
    ld de,(p_previous)
    ld (p_previous),hl
    or a
    sbc hl,de
    ret z
    ld bc,(0x4025)
    ld a,c
    inc a
    ret z ; released / shift alone: remember release but enqueue nothing
    call 0x07BD ; actual ROM DECODE, carry validates single-key+shift
    ret nc
    ld a,(hl)
    cp 118 ; Enter
    jr z,ponder_enter
    cp 119 ; shifted0 RUBOUT
    jr z,ponder_delete
    ld c,a
    ld a,(p_count)
    cp 8
    jr c,ponder_store
    cp 9
    ret nc
    inc a
    ld (p_count),a ; sticky overflow: parser rejects length9
    ret
ponder_store:
    ld e,a
    ld d,0
    ld hl,p_text
    add hl,de
    ld (hl),c
    inc a
    ld (p_count),a
    ret
ponder_delete:
    ld a,(p_count)
    cp 9
    ret nc
    or a
    ret z
    dec a
    ld (p_count),a
    ret
ponder_enter:
    ld a,1
    ld (p_done),a
    ret