; Two real plies only. RNG is not part of game undo.
BOOK_RNG: EQU 0x73d2
book_mix:
 ld a,r
 ld hl,0x4034 ; ZX81 FRAMES low byte (16436), changes in SLOW input
 xor (hl)
 ld hl,BOOK_RNG
 xor (hl)
 jr nz,book_mix_store
 inc a
book_mix_store:
 ld (hl),a
 ret
book_random:
 ld a,(BOOK_RNG)
 or a
 jr nz,book_step
 inc a
book_step:
 srl a
 jr nc,book_random_store
 xor 0xB8
book_random_store:
 ld (BOOK_RNG),a
 ret
; CMD6: strict identity and bounded history exclude terminal/claim roots.
; core_try owns legal validation on a hit; level_budget owns it on a miss.
book_budget:
 xor a
 ld (API+119),a
 ld a,(API+18)
 inc a
 jp z,core_claim ; preserve the public BEST_FROM=255 claim sentinel
 call book_choose
 ld a,(API+119)
 or a
 jr nz,input_selected_commit
 jp level_budget
book_choose: ; both callers clear API+119 before checking claim sentinel
 ld a,(CU)
 or a
 ret nz
 ; HC+1 bounds every replayed root occurrence, even adversarial base/log bytes.
 ; HC<=1 implies repetition<3; CH is independently exact0/1 below.
 ld a,(HC)
 cp 2
 ret nc
 ld a,(GAME_COUNT)
 cp 2
 ret nc
 ld b,a
 ld a,(CS)
 rrca
 rrca
 rrca
 cp b
 ret nz
 ld a,(CR)
 cp 15
 ret nz
 ld hl,(CW)
 ld de,0x7404
 ; The successful CP 15 above already established carry=0.
 sbc hl,de
 ret nz
 ld hl,book_white
 ld a,b
 or a
 jr z,book_initial
 ; Identify the exact first real move, then reverse only its two board cells.
 ld de,(GAME_MOVES)
 ld a,(GAME_MOVES+2)
 and 7 ; promotion value only; capture flags never become commit promotion
 ret nz
 ld b,4
book_find_white:
 ld a,(hl)
 inc hl
 cp e
 jr nz,book_skip_white
 ld a,(hl)
 cp d
 jr z,book_found_white
book_skip_white:
 inc hl
 djnz book_find_white
 ret
book_found_white:
 ld a,5
 sub b
 add a,a
 add a,a
 add a,a
 ld hl,book_white
 add a,l ; base plus largest block offset on one page (link audit)
 ld l,a
 push hl
 call book_swap
 push de
 ld b,0
 call core_start_board
 pop de
 call book_swap
 pop hl
 ret nz
 ; CE/CH word: pawn double step, or absent EP and quiet knight clock1.
 push hl
 ld h,0
 ld a,e
 add a,16
 ld l,a
 ld a,e
 cp 6
 jr nz,book_ep_clock
 ld hl,0x01FF
book_ep_clock:
 ld de,(CE)
 or a
 sbc hl,de
 pop hl
 ret nz
 jr book_pick
book_initial:
 ld a,(CE)
 inc a
 ret nz
 ld a,(CH)
 or a
 ret nz
 push hl
 ld b,0
 call core_start_board
 pop hl
 ret nz
book_pick:
 ; book_random changes only AF: the table pointer in HL needs no stack copy.
 call book_random
 cp 253
 jr nc,book_pick
 and 3
 add a,a
 ld e,a
 ld d,0
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ld (API+18),de
 xor a
 ld (API+20),a
 inc a
 ld (API+119),a
 ret
; Compare every board cell, including the 0x88 gaps, to the orthodox start.
; Exchange the two cells; does not alter flags, DE, history or rule metadata.
book_swap:
 ld h,0x6d
 ld l,e
 set 7,l
 ld c,(hl)
 ld l,d
 set 7,l
 ld a,(hl)
 ld (hl),c
 ld l,e
 set 7,l
 ld (hl),a
 ret
book_white:
 defb 0x14,0x34, 0x13,0x33, 0x12,0x32, 0x06,0x25
 ; vs e4: e5,c5,e6,c6
 defb 0x64,0x44, 0x62,0x42, 0x64,0x54, 0x62,0x52
 ; vs d4: d5,Nf6,e6,c5
 defb 0x63,0x43, 0x76,0x55, 0x64,0x54, 0x62,0x42
 ; vs c4: e5,Nf6,c5,e6
 defb 0x64,0x44, 0x76,0x55, 0x62,0x42, 0x64,0x54
 ; vs Nf3: d5,Nf6,c5,g6
 defb 0x63,0x43, 0x76,0x55, 0x62,0x42, 0x66,0x56
book_end: