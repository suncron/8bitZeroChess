; Native orthodox 0x88 Z80 rules. No ROM calls.
CF: EQU 0x6d02
CT: EQU 0x6d03
CP: EQU 0x6d04
CS: EQU 0x6d05
CR: EQU 0x6d06
CE: EQU 0x6d07
CH: EQU 0x6d08
CW: EQU 0x6d09
CB: EQU 0x6d0a
CK: EQU 0x6d0b
CN: EQU 0x6d0c
CI: EQU 0x6d0e
CU: EQU 0x6d30
GF: EQU 0x6d31
GT: EQU 0x6d32
GP: EQU 0x6d33
AT: EQU 0x6d34
AC: EQU 0x6d35
AS: EQU 0x6d36
GX: EQU 0x6d37
GY: EQU 0x6d38
DX: EQU 0x6d39
DY: EQU 0x6d3a
AX: EQU 0x6d3b
AY: EQU 0x6d3c
DIR: EQU 0x6d3d
REQ: EQU 0x6d3e
HC: EQU 0x6d3f
HS: EQU 0x6d40
HE: EQU 0x6d41
HBASE: EQU 0x7200
HWORK: EQU 0x7240
HLOG: EQU 0x7280
; Persistent game/UI state; outside the 150-pair reversible log.
GAME_UNDO: EQU 0x73ac
GAME_HISTORY: EQU 0x73bc ; HC,HS,HE before last real commit
GAME_VALID: EQU 0x73bf
GAME_MOVES: EQU 0x73c0 ; six newest-first triples through 0x73d1; promotion low3/capture bit7
GAME_EVICT: EQU 0x73da
GAME_COUNT: EQU 0x73d7
GAME_OLDCOUNT: EQU 0x73d8
GAME_RESULT: EQU 0x73d9 ; pre-commit adjudication, independent of later HUMAN changes
GAME_NUMBER: EQU 0x73d3 ; unsigned fullmove number, modulo 65536, initially 1
MOVE_STATS: EQU 0x73dd ; completed unsigned16, maximum observed ply byte; ends 0x73df
GAME_OLDNUMBER: EQU 0x73d5 ; exact pre-commit number for one-halfmove undo
HUMAN: EQU 0x6d2f ; assigned human color, not current side

core_init:
 call g_reset
 ld hl,0x6d00
 ld de,0x6d01
 ld bc,127
 ld (hl),0
 ldir
 ld b,1
 call core_start_board
 ld hl,0xff0f ; CE:CR
 ld (CR),hl
 ld a,h
 ld (0x6d23),a
 ld hl,0x7404 ; CB:CW
 ld (CW),hl
 ; INIT owns all persistent tail bytes, independently of HC/root generation.
 ld hl,GAME_UNDO
 ld de,GAME_UNDO+1
 ld bc,51
 ld (hl),0
 ldir
 ld a,1
 ld (GAME_NUMBER),a
 ld (API+66),a ; initial UI level, without a live BASIC POKE expression
 call history_reset
 jp history_work_from_board
core_back:
 defb 4,2,3,5,6,3,2,4

core_start_board:
 ld de,BOARD
book_cell:
 ld a,e
 and 8
 ld c,0
 jr nz,book_compare
 ld a,e
 and 0x70
 cp 0x20
 jr c,core_start_white
 cp 0x60
 jr c,book_compare
 ld c,8
 xor 0x70 ; reflect Black ranks to the White 0/0x10 pair
core_start_white:
 or a
 jr z,book_back_white
 inc c
 jr book_compare
book_back_white:
 ld a,e
 and 7
 ld hl,core_back
 add a,l
 ld l,a
 ; core_back..core_back+7 on one page (link audit)
core_start_no_carry:
 ld a,c
 or (hl)
 ld c,a
book_compare:
 bit 0,b
 jr z,core_start_compare
 ld a,c
 ld (de),a
 jr core_start_next
core_start_compare:
 ld a,(de)
 cp c
 ret nz
core_start_next:
 inc e
 ld a,e
 or a
 jr nz,book_cell
 ret ; OR A already established zero

; Target-centric boolean attacks. Only AT/AC scratch, no bitmap writes.
core_no:
 xor a
 ret
core_vectors:
 defb 1,255,16,240,15,17,241,239,2,254
core_knights:
 defb 33,31,18,14,242,238,225,223
core_pawns:
 defb 16,32,15,17
core_move_descriptors:
 defb 18,4,10,8,4,4,0,4,0,8,0,10
; A = target (valid 0x88), C = attacking color (0/8). Returns A=0/1, Z on 0.
; AF/BC/DE/HL clobbered. DE walks the tables, HL stays on the board page.
; No local stack, index registers, alternate registers, or board writes.
is_attacked:
 ld (AT),a
 or 0x80
 ld l,a
 ld a,c
 ld (AC),a
 ld c,l ; page-biased target while probing knights
 ld h,0x6d
 ld de,core_knights
 ld b,8
core_attack_knight:
 ld a,(de)
 inc de
 add a,c
 ld l,a
 and 0x88
 cp 0x80
 jr nz,core_attack_knext
 ld a,(AC)
 xor (hl)
 cp 2
 jr z,core_attack_found
core_attack_knext:
 djnz core_attack_knight
 ld de,core_vectors
 ld b,8
core_attack_dir:
 ld a,(de)
 inc de
 ld c,a
 ld a,(AT)
 or 0x80
core_attack_ray:
 add a,c
 ld l,a
 and 0x88
 cp 0x80 ; valid board byte has bit 7 set and bit 3 clear
 jr nz,core_attack_next
 ld a,(hl)
 or a
 ld a,l
 jr z,core_attack_ray
 ld a,(AC)
 xor (hl)
 cp 8
 jr nc,core_attack_next
 cp 5
 jr z,core_attack_found
 ld h,a ; temporary normalized type, no board reads until H is restored
 ld a,b
 cp 5
 ld a,h
 jr c,core_attack_diag
 cp 4
 jr z,core_attack_found
 jr core_attack_adjacent
core_attack_diag:
 cp 3
 jr z,core_attack_found
core_attack_adjacent:
 ld a,(AT)
 or 0x80
 add a,c
 cp l
 jr nz,core_attack_next
 ld a,h
 cp 6
 jr z,core_attack_found
 cp 1
 jr nz,core_attack_next
 ld a,b
 cp 5
 jr nc,core_attack_next
 ld a,(AC)
 rrca
 rrca
 rrca
 rrca
 xor c
 jp m,core_attack_found
core_attack_next:
 ld h,0x6d
 djnz core_attack_dir
 xor a
 ret
core_attack_found:
 xor a
 inc a
 ret
core_next_square:
 inc a
 bit 3,a
 ret z
 add a,8
 ret

; Frame index (not resulting active ply): 0..15 remain at $7000.
; Index 16 is only a temporary legal/EP probe at active ply 16.
; Never use it to record the 16th permanent/tactical make (uses slot 15).
CORE_PROBE16_ADDR: EQU 0x71a8
core_undo_ptr:
 ld a,(CU)
core_undo_index:
 cp 16
 jr z,core_undo_probe16
 ld l,a
 ld h,0
 ld de,0x7000
core_node_scaled:
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,de
 push hl
 pop IY
 ret
core_undo_probe16:
 ld iy,CORE_PROBE16_ADDR
 ret
make_move:
 call core_undo_ptr
 ld hl,CU
 inc (hl)
 ld a,(CF)
 ld (IY+0),a
 call core_probe_ptr
 ld a,(hl)
 ld (IY+2),a
 call n_zero
 ld a,(CT)
 ld (IY+1),a
 ld (IY+4),a
 ld l,a
 set 7,l
 ld a,(hl)
 ld (IY+3),a
 ld (IY+5),255
 ld hl,CS
 push IY
 pop de
 ld bc,7
 ; Undo record addresses are 8-byte aligned (regular stride 16); OR 7 = +7.
 ld a,e
 or 7
 ld e,a
 ldir
 ld a,(CI)
 ld (IY+13),a
 ld a,(0x6d23)
 ld (IY+14),a
 ld a,(CK)
 ld (IY+15),a
 xor a
 ld (CI),a
 ld a,255
 ld (CE),a
 ld (0x6d23),a
 ld hl,CH
 ld a,(hl)
 cp 150
 jr nc,core_make_hm
 inc (hl)
core_make_hm:
 ld a,(IY+3)
 or a
 call nz,core_irrev
 ld a,(IY+2)
 and 7
 cp 1
 jr nz,core_make_nonpawn
 call core_irrev
 ld hl,(CF)
 ld a,h
 sub l
 add a,32
 and 0xBF
 jr nz,core_make_ep_capture
core_make_ep_set:
 ; HL still holds CF:CT from the displacement test above.
 ld a,l
 add a,h
 srl a
 ld (CE),a
core_make_ep_capture:
 ld a,(IY+1)
 cp (IY+9)
 jr nz,core_make_promote
 ld a,(IY+3)
 or a
 jr nz,core_make_promote
 ld a,(IY+0)
 and 0x70
 ld b,a
 ld a,(IY+1)
 and 7
 or b
 ld (IY+4),a
 call core_probe_ptr
 ld a,(hl)
 ld (IY+3),a
 call n_zero
core_make_promote:
 ld a,(CP)
 or a
 jr z,core_make_nonpawn
 ld b,a
 ld a,(IY+2)
 and 8
 or b
 jr core_make_place
core_make_nonpawn:
 ld a,(IY+2)
core_make_place:
 ld l,(IY+1)
 set 7,l
 ld h,0x6d
 call n_store
 ld a,(IY+2)
 and 7
 cp 6
 jr nz,core_make_rights
 ld a,(IY+7)
 or a
 ld a,(IY+1)
 jr nz,core_make_bking
 ld (CW),a
 ld a,(CR)
 and 12
 jr core_make_kingrights
core_make_bking:
 ld (CB),a
 ld a,(CR)
 and 3
core_make_kingrights:
 ld (CR),a
 ld hl,(CF)
 ld a,h
 sub l
 cp 2
 jr z,core_make_ks
 cp 254
 jr nz,core_make_rights
 ld a,(IY+0)
 sub 4
 ld b,a
 ld a,(IY+0)
 dec a
 jr core_make_rook
core_make_ks:
 ld a,(IY+0)
 add a,3
 ld b,a
 ld a,(IY+0)
 inc a
core_make_rook:
 ld (IY+6),a
 ld (IY+5),b
 ld l,b
 set 7,l
 ld h,0x6d
 ld b,(hl)
 call n_zero
 ld l,a
 set 7,l
 ld a,b
 call n_store
core_make_rights:
 ld a,(IY+0)
 call core_clear_right
 ld a,(IY+1)
 call core_clear_right
 ld a,(CR)
 cp (IY+8)
 jr z,core_make_side
 ld a,1
 ld (CI),a
core_make_side:
 ld a,(CS)
 xor 8
 ld (CS),a
 ret
core_irrev:
 xor a
 ld (CH),a
 inc a
 ld (CI),a
 ret
core_clear_right:
 ld hl,CR
 ld b,254
 cp 0
 jr z,core_right_mask
 ld b,253
 cp 7
 jr z,core_right_mask
 ld b,251
 cp 112
 jr z,core_right_mask
 ld b,247
 cp 119
 ret nz
core_right_mask:
 ld a,b
 and (hl)
 ld (hl),a
 ret
unmake_move:
 ld hl,CU
 dec (hl)
 call core_undo_ptr
 ld l,(IY+1)
 set 7,l
 ld h,0x6d
 call n_zero
 ld l,(IY+0)
 set 7,l
 ld a,(IY+2)
 call n_store
 ld l,(IY+4)
 set 7,l
 ld a,(IY+3)
 call n_store
 ld a,(IY+5)
 cp 255
 jr z,core_unmake_meta
 ld l,(IY+6)
 set 7,l
 ld a,(hl)
 call n_zero
 ld l,(IY+5)
 set 7,l
 call n_store
core_unmake_meta:
 push IY
 pop hl
 ld de,7
 add hl,de
 ld de,CS
 ld bc,7
 ldir
 ld a,(IY+13)
 ld (CI),a
 ld a,(IY+14)
 ld (0x6d23),a
 ld a,(IY+15)
 ld (CK),a
 ret

root_gen:
 ld hl,(CF)
 push hl
 ld a,(CP)
 push af
 ld a,(0x6d70)
 push af
 xor a
 ld (0x6d70),a
 ld (CN),a
 ld (CN+1),a
 ld (GF),a
 ld a,255
 ld (0x6d23),a
core_gen_from:
 ld a,(GF)
 call core_probe_ptr
 ld a,(hl)
 or a
 jp z,core_gen_nextfrom
 ld b,a
 and 8
 ld c,a
 ld a,(CS)
 cp c
 jp nz,core_gen_nextfrom
 ld a,b
 ld (GP),a
; Direct natural-order emission. No bitmap and no sorting.
; HL cursor is stacked per direction; BC/DE are preserved across the legal
; candidate consumer (which restores both board cells before returning).
core_gen_piece:
 ld a,(GP)
 and 7
 dec a
 add a,a
 ld e,a
 ld d,0
 ld hl,core_move_descriptors
 add hl,de
 ld e,(hl)
 inc hl
 ld b,(hl)
 ld hl,core_vectors
 add hl,de
 ld a,(GP)
 and 7
 ld d,a
core_emit_direction:
 ld c,(hl)
 inc hl
 push hl
 ld a,d
 cp 1
 jr nz,core_emit_source
 ld a,(CS)
 or a
 jr z,core_emit_source
 ld a,c
 neg
 ld c,a
core_emit_source:
 ld a,(GF)
 ld e,a
core_emit_ray:
 ld a,e
 add a,c
 ld e,a
 and 0x88
 jr nz,core_emit_next
 ld a,e
 ld (GT),a
 push bc
 push de
 call core_gen_to
 pop de
 pop bc
 ld a,d
 cp 3
 jr c,core_emit_next
 cp 6
 jr z,core_emit_next
 ld l,e
 set 7,l
 ld h,0x6d
 ld a,(hl)
 or a
 jr z,core_emit_ray
core_emit_next:
 pop hl
 djnz core_emit_direction
 jp core_gen_nextfrom
core_gen_to:
 ld a,(GT)
 ld e,a
 call core_probe_ptr
 ld a,(GF)
 ld d,a
 ld a,(hl)
 or a
 jr z,core_gen_empty
 ld b,a
 and 7
 cp 6
 ret z ; core_gen_nextto is exactly RET
 ld a,b
 and 8
 ld c,a
 ld a,(CS)
 cp c
 ret z ; core_gen_nextto is exactly RET
core_gen_empty:
 ld a,(GP)
 and 7
 cp 1
 jr z,core_gen_pawn
 cp 6
 jr nz,core_gen_candidate
 ld a,e
 sub d
 add a,2
 and 0xFB
 jr nz,core_gen_candidate
 jp core_gen_castle
core_gen_special:
 ld a,1
 jr core_gen_probe_kind
core_gen_pawn:
 ; Only {+/-16,+/-32,+/-15,+/-17} are emitted for this pawn.
 ; File equality separates pushes. Bit4 toggles on a one-rank push only.
 ld a,e
 xor d
 ld b,a
 and 7
 jr nz,core_gen_pcapture
 bit 4,b
 jr nz,core_gen_pforward
core_gen_pdouble:
 ld a,d
 and 0x70
 ld c,a
 ld a,(CS)
 or a
 ld a,16
 jr z,core_gen_pstart
 ld a,96
core_gen_pstart:
 cp c
 ret nz ; core_gen_nextto is exactly RET
 ld a,d
 add a,e
 srl a
 ld l,a
 set 7,l
 ld a,(hl)
 or a
 ret nz ; core_gen_nextto is exactly RET
 ld l,e
 set 7,l
core_gen_pforward:
 ld a,(hl)
 or a
 ret nz ; core_gen_nextto is exactly RET
 jr core_gen_candidate
core_gen_pcapture:
 ld a,(hl)
 or a
 jr nz,core_gen_candidate
 ld a,(CE)
 cp e
 ret nz ; core_gen_nextto is exactly RET
 jr core_gen_special
core_gen_candidate:
 xor a
core_gen_probe_kind:
 ld (AS),a
 xor a
 ld (CP),a
 ld a,(GP)
 and 7
 cp 1
 jr nz,core_gen_probe
 ld a,(GT)
 add a,16
 and 0x60
 jr nz,core_gen_probe
core_gen_promotion:
 ld a,2
 ld (CP),a
core_gen_probe:
 ld hl,(GF)
 ld (CF),hl
 call core_probe
 jr nz,core_gen_promonext
 ld hl,(CN)
 call core_gen_ptr
 call m_pack
 ld (hl),e
 inc hl
 ld (hl),d
 ld hl,(CN)
 inc hl
 ld (CN),hl
 ld a,(GP)
 and 7
 cp 1
 jr nz,core_gen_promonext
 ld a,(CE)
 ld b,a
 ld a,(GT)
 cp b
 jr nz,core_gen_promonext
 ld (0x6d23),a
core_gen_promonext:
 ld a,(CP)
 or a
 ret z ; core_gen_nextto is exactly RET
 ld hl,CP
 inc (hl)
 ld a,(hl)
 cp 6
 jr c,core_gen_probe
core_gen_nextto:
 ret
core_gen_nextfrom:
 ld a,(GF)
 call core_next_square
 ld (GF),a
 cp 128
 jp c,core_gen_from
 ld a,(CS)
 call core_king_check
 ld (CK),a
 ld a,(CU)
 or a
 jr nz,core_gen_history
 ld a,(HC)
 or a
 jr nz,core_gen_history
 ld a,(0x6d23)
 ld (HE),a
core_gen_history:
 call history_count
 call core_terminal
 pop af
 ld (0x6d70),a
 pop af
 ld (CP),a
 pop hl
 ld (CF),hl
 ret
core_gen_castle:
 call core_castle
 or a
 ret z ; core_gen_nextto is exactly RET
 jp core_gen_special

; Legal generation only: suspended NN cache, no history/meta changes.
; Full special probes retained for king two-step and empty-target EP.
core_probe:
 ld a,(AS)
 or a
 jr nz,core_probe_full
core_probe_lean:
 ld de,(GF)
 ld l,e
 set 7,l
 ld h,0x6d
 ld (hl),0
 push hl
 ld l,d
 set 7,l
 ld b,(hl)
 push bc
 push hl
 ; This scratch position is read only for enemy attacks. A promotion
 ; blocks exactly like its same-color pawn; full make still promotes.
 ld a,(GP)
 ld (hl),a
 ; Compute attacker C first; C=0 means the mover's cached king is Black.
 ld a,(CS)
 xor 8
 ld c,a
 or a
 ld a,(CB)
 jr z,core_probe_cachedking
 ld a,(CW)
core_probe_cachedking:
 ld hl,GF
 cp (hl)
 jr nz,core_probe_attack
 ld a,(GT)
core_probe_attack:
 call is_attacked
 pop hl
 pop bc
 ld (hl),b
 pop hl
 ld b,a
 ld a,(GP)
 ld (hl),a
 ld a,b
 ret
core_probe_ptr:
 ld l,a
 set 7,l
 ld h,0x6d
 ret
core_probe_full:
 call make_move
 ld a,(CS)
 xor 8
 call core_king_check
 push af
 call unmake_move
 pop af
 ret

core_castle:
 ld a,(CS)
 or a
 ld a,4
 jr z,core_castle_home
 ld a,116
core_castle_home:
 cp d
 jr nz,core_castle_no
 ld a,e
 cp d
 ld bc,0x0201
 jr nc,core_castle_dir
 ld bc,0x01ff
core_castle_dir:
 ld a,(CS)
 or a
 jr z,core_castle_right
 sla b
 sla b
core_castle_right:
 ld a,(CR)
 and b
 jr z,core_castle_no
 ld a,c
 ld (DIR),a
 ld a,d
 add a,c
 call core_probe_ptr
 ld a,(hl)
 or a
 jr nz,core_castle_no
 ld l,e
 set 7,l
 ld a,(hl)
 or a
 jr nz,core_castle_no
 ld a,c
 cp 255
 jr nz,core_castle_rook_k
 ld a,d
 sub 3
 ld l,a
 set 7,l
 ld a,(hl)
 or a
 jr nz,core_castle_no
 dec l
 jr core_castle_rook_check
core_castle_no:
 xor a
 ret
core_castle_rook_k:
 ld a,d
 add a,3
 ld l,a
 set 7,l
core_castle_rook_check:
 ld a,(CS)
 or 4
 cp (hl)
 jr nz,core_castle_no
 push de
 ld a,(CS)
 xor 8
 ld c,a
 ld a,d
 call is_attacked
 pop de
 or a
 jr nz,core_castle_no
 ; Remove king while testing transit, avoiding discovered attacks.
 ld l,d
 set 7,l
 ld h,0x6d
 ld b,(hl)
 ld (hl),0
 push bc
 push de
 ld a,(DIR)
 add a,d
 ld b,a
 ld a,(CS)
 xor 8
 ld c,a
 ld a,b
 call is_attacked
 pop de
 pop bc
 ld l,d
 set 7,l
 ld h,0x6d
 ld (hl),b
 xor 1
 ret

core_terminal:
 xor a
 ld (0x6d01),a
 ld (0x6d21),a
 ld hl,(CN)
 ld a,h
 or l
 jr nz,core_terminal_draws
 ld a,(CK)
 or a
 ld a,2
 jr z,core_terminal_set
 dec a
core_terminal_set:
 ld (0x6d01),a
 ret
core_terminal_draws:
 ld a,(CH)
 cp 150
 jr nc,core_draw
 ld a,(0x6d22)
 cp 5
 jr nc,core_draw
 call core_dead
 or a
 jr nz,core_draw
 ld a,(CH)
 cp 100
 jr nc,core_claimable
 ld a,(0x6d22)
 cp 3
 ret c
core_claimable:
 ld a,1
 ld (0x6d21),a
 ; Preserve legacy hypothetical claim policy independently of assignment.
 ; Search classifies an optional claim as an UNPROVEN zero, never mate proof.
 ld a,(CU)
 or a
 jr z,core_real_claim_policy
 ld a,(CS)
 or a
 ret z
 jr core_draw
core_real_claim_policy:
 ld a,(HUMAN)
 ld b,a
 ld a,(CS)
 cp b
 ret z
core_draw:
 ld a,3
 ld (0x6d01),a
 ret
; K/K, K minor/K, bishops exclusively on one square color.
core_dead:
 ld bc,255
 ld de,0
core_dead_loop:
 ld l,e
 set 7,l
 ld h,0x6d
 ld a,(hl)
 and 7
 jr z,core_dead_next
 cp 6
 jr z,core_dead_next
 cp 2
 jr z,core_dead_knight
 cp 3
 jr nz,core_dead_no
 inc b
 ld a,e
 rrca
 rrca
 rrca
 rrca
 xor e
 and 1
 cp c
 jr z,core_dead_next
 bit 7,c
 jr z,core_dead_no
 ld c,a
 jr core_dead_next
core_dead_knight:
 inc b
 inc d
core_dead_next:
 ld a,e
 call core_next_square
 ld e,a
 cp 128
 jr c,core_dead_loop
 ld a,b
 cp 2
 jr c,core_dead_yes
 ld a,d
 or a
 jr z,core_dead_yes
core_dead_no:
 xor a
 ret
core_dead_yes:
 xor a
 inc a
 ret

core_try:
 ; Preserve actual adjudication before legal generation can apply claim policy.
 ; Rejected-input/error status is not a terminal game result.
 ld a,(0x6d01)
 cp 4
 jr c,core_try_save_result
 xor a
core_try_save_result:
 push af
 call root_gen
 ; Packed comparison must not alias invalid original triples.
 ld a,(CF)
 ld hl,CT
 or (hl)
 and 0x88
 jr nz,core_try_illegal
 ld a,(CP)
 and 248
 jr nz,core_try_illegal
 call m_pack
 ld hl,MOVES
 ld bc,(CN)
core_try_loop:
 ld a,b
 or c
 jr z,core_try_illegal
 ld a,(hl)
 cp e
 jr nz,core_try_skip
 inc hl
 ld a,(hl)
 cp d
 dec hl
 jr z,core_try_found
core_try_skip:
 inc hl
 inc hl
 dec bc
 jr core_try_loop
core_try_found:
 pop af
 ld (GAME_RESULT),a
 ld hl,HC
 ld de,GAME_HISTORY
 ld bc,3
 ldir
 call make_move
 ; Save the actual move BEFORE history_commit and root_gen legality probes.
 ld hl,0x7000
 ld de,GAME_UNDO
 ld bc,16
 ldir
 ld a,1
 ld (GAME_VALID),a
 call core_record_move
 call history_commit
 call tree_advance
 xor a
 ld (CU),a
 ld a,(0x6d0f)
 ld (REQ),a
 xor a
 ld (0x6d0f),a
 call root_gen
 ld a,(REQ)
 or a
 ret z
core_claim_test:
 ld a,(CH)
 cp 100
 jp nc,core_draw
 ld a,(0x6d22)
 cp 3
 jp nc,core_draw
 ret
core_try_illegal:
 pop af
core_illegal:
 xor a
 ld (0x6d0f),a
 ld a,4
 ld (0x6d01),a
 ret
core_claim:
 call root_gen
 call core_claim_test
 jr c,core_illegal ; both rejected comparisons retain carry; core_draw clears it
 ret


; Display history only changes on successful real commits, never make_move.
core_record_move:
 call stats_commit
 ld hl,(GAME_NUMBER)
 ld (GAME_OLDNUMBER),hl
 ld a,(CS)
 or a
 jr nz,core_record_number
 inc hl
 ld (GAME_NUMBER),hl
core_record_number:
 ld hl,GAME_MOVES+15
 ld de,GAME_EVICT
 ld bc,3
 ldir
 ld a,(GAME_COUNT)
 ld (GAME_OLDCOUNT),a
 cp 6
 jr z,core_record_shift
 inc a
 ld (GAME_COUNT),a
core_record_shift:
 ld hl,GAME_MOVES+14
 ld de,GAME_MOVES+17
 ld c,15 ; previous LDIR left B=0
 lddr
 ld hl,CF
 ld de,GAME_MOVES
 ld c,3 ; LDDR left B=0
 ldir
 ; Saved actual unmake record includes the captured pawn for en passant.
 ld a,(GAME_UNDO+3)
 or a
 ret z
 dec de
 ex de,hl
 set 7,(hl)
 ret

; One real halfmove only. Hypothetical make/unmake never owns GAME_UNDO.
core_game_undo:
 call tree_invalidate
 ld a,(GAME_VALID)
 or a
 jr z,core_illegal
 xor a
 ld (GAME_VALID),a
 call stats_clear
 ld (0x6d0f),a
 ld (0x6d70),a ; invalidate NN cache after changing the position
 ld hl,GAME_UNDO
 ld de,0x7000
 ld bc,16
 ldir
 ld a,1
 ld (CU),a
 call unmake_move
 ld hl,GAME_HISTORY
 ld de,HC
 ld bc,3
 ldir
 ; Reset destroys HBASE, never HLOG. Reconstruct the prior base backwards
 ; from the restored pre-move board and its still-intact reversible prefix.
 ld hl,BOARD
 ld de,HBASE
 ld b,8
 call history_copy_row
 ld a,(HC)
 ld b,a
core_undo_history:
 ld a,b
 or a
 jr z,core_undo_ready
 dec b
 ld l,b
 ld h,0
 add hl,hl
 ld de,HLOG
 add hl,de
 ld a,(hl)
 call history_sq64
 ld e,a
 inc hl
 ld a,(hl)
 call history_sq64
 ld l,a
 ld h,0x72
 ld a,(hl)
 ld (hl),0
 ld l,e
 ld (hl),a
 jr core_undo_history
core_undo_ready:
 ld hl,GAME_MOVES+3
 ld de,GAME_MOVES
 ld c,15 ; loop exits with B=0
 ldir
 ld hl,GAME_EVICT
 ld c,3 ; previous LDIR left B=0
 ldir
 ld a,(GAME_OLDCOUNT)
 ld (GAME_COUNT),a
 ld hl,(GAME_OLDNUMBER)
 ld (GAME_NUMBER),hl
 call root_gen
 ; Undo restores the previous adjudication; it must not make a new claim
 ; just because X changed the human assignment after the committed move.
 ld a,(GAME_RESULT)
 ld (0x6d01),a
 ret

; Exact history: 64-byte base,64-byte replay,150 reversible pairs.
history_reset:
 xor a
 ld (HC),a
 ld a,(CS)
 ld (HS),a
 ld a,(CE)
 ld (HE),a
 ld hl,BOARD
 ld de,HBASE
 ld b,8
history_copy_row:
 push bc
 ld bc,8
 ldir
 ld bc,8
 add hl,bc
 pop bc
 djnz history_copy_row
 ret
history_commit:
 ld a,(CI)
 or a
 jr nz,history_reset
 ld a,(HC)
 cp 150
 jr nc,history_reset
 ld l,a
 ld h,0
 add hl,hl
 ld de,HLOG
 add hl,de
 ld a,(CF)
 ld (hl),a
 inc hl
 ld a,(CT)
 ld (hl),a
 ld hl,HC
 inc (hl)
 ret
history_count:
 ld a,1
 ld (0x6d22),a
 ld a,(CU)
 or a
 jr z,history_real
 ld a,(0x6d2a)
 or a
 ret z
 jp history_search_count
history_real:
 ld hl,HBASE
 ld de,HWORK
 ld bc,64
 ldir
 ld a,(HS)
 ld (GX),a
 xor a
 ld (GY),a
history_replay:
 ld a,(GX)
 ld b,a
 ld a,(CS)
 cp b
 jr nz,history_advance
 ld a,(GY)
 or a
 jr nz,history_compare_ep_none
 ld a,(HE)
 ld b,a
 ld a,(0x6d23)
 cp b
 jr nz,history_advance
 jr history_compare_position
history_compare_ep_none:
 ld a,(0x6d23)
 cp 255
 jr nz,history_advance
history_compare_position:
 call history_compare
 call z,history_increment
history_advance:
 ld a,(GY)
 ld b,a
 ld a,(HC)
 cp b
 jr z,history_done
 ld l,b
 ld h,0
 add hl,hl
 ld de,HLOG
 add hl,de
 ld a,(hl)
 call history_sq64
 ld e,a
 inc hl
 ld a,(hl)
 call history_sq64
 ld l,e
 ld h,0x72
 set 6,l
 ld b,(hl)
 ld (hl),0
 ld l,a
 set 6,l
 ld (hl),b
 ld a,(GX)
 xor 8
 ld (GX),a
 ld a,(GY)
 inc a
 ld (GY),a
 jr history_replay
history_done:
 ; Only a real root is already included by the real-history replay.
 ld a,(CU)
 or a
 ret nz
 ; Replay includes current position; initial count1 removes it.
 ld a,(0x6d22)
 dec a
 jr nz,history_store
 inc a
history_store:
 ld (0x6d22),a
 ret
history_sq64:
 ld c,a
 rrca
 xor c
 and 56
 xor c
 and 63
 or a
 ret
; Search-only exact repetition. Replay reversible hypothetical moves BACKWARD
; in HWORK, never in BOARD or the real log. Stop before any irreversible edge.
; API37 index,38 barrier,42 enable are private audited unused API bytes.
history_search_count:
 ld a,(CU)
 ld (0x6d25),a
 ld a,(CI)
 ld (0x6d26),a
 call history_work_from_board
history_path_loop:
 ld a,(0x6d26)
 or a
 ret nz
 ld a,(0x6d25)
 dec a
 ld (0x6d25),a
 ; Root is counted exactly once by the real-history replay, not here.
 jp z,history_real
 call core_undo_index
 ld a,(IY+1)
 call history_sq64
 ld l,a
 set 6,l
 ld h,0x72
 ld b,(hl)
 ld (hl),0
 ld a,(IY+0)
 call history_sq64
 ld l,a
 set 6,l
 ld (hl),b
 ld a,(IY+7)
 ld b,a
 ld a,(CS)
 cp b
 jr nz,history_path_next
 ld a,(IY+14)
 ld b,a
 ld a,(0x6d23)
 cp b
 jr nz,history_path_next
 call history_compare
 call z,history_increment
history_path_next:
 ld a,(IY+13)
 ld (0x6d26),a
 jr history_path_loop
history_work_from_board:
 ld hl,BOARD
 ld de,HWORK
 ld b,8
 jp history_copy_row
history_compare:
 ld hl,BOARD
 ld de,HWORK
 ld b,8
history_compare_row:
 ld c,8
history_compare_byte:
 ld a,(de)
 cp (hl)
 ret nz
 inc hl
 inc de
 dec c
 jr nz,history_compare_byte
 ld a,l
 add a,8
 ld l,a
 djnz history_compare_row
 xor a
 ret
history_increment:
 ld hl,0x6d22
 inc (hl)
 ret
core_end:


; Input A=king side (0/8). Tail-call preserves the attack boolean ABI.
core_king_check:
 xor 8
 ld c,a
 or a
 ld a,(CB)
 jr z,core_king_target
 ld a,(CW)
core_king_target:
 jp is_attacked

core_gen_ptr:
 add hl,hl
 ld de,MOVES
 add hl,de
 ret

; Snapshot successful real moves only; API+26 is actual completed simulations.
; API+24 is NN calls and can differ. INIT zeros these three owned tail bytes.
stats_commit:
 ld a,(API)
 cp 11
 jr z,stats_engine
 cp 10
 jr z,stats_engine
 cp 6
 jr nz,stats_clear
stats_engine:
 ld a,(API+119)
 or a
 jr nz,stats_clear
 ld hl,(API+26)
 ld a,(API+32)
 jr stats_store
stats_clear:
 ld hl,0
 xor a
stats_store:
 ld (MOVE_STATS),hl
 ld (MOVE_STATS+2),a
 ret
; Lossless two-byte legal move ABI. Low6 of each byte is square64.
; Promotion low2 bits in byte0 bits6..7; promotion bit2 in byte1 bit6.
; CF/CT/CP remain original 0x88 / 0..5 throughout the public/core API.
; HL preserved; DE packed word; AF/BC clobbered. Valid triple input only.
m_pack:
 ld a,(CF)
 call history_sq64
 ld e,a
 ld a,(CP)
 rrca
 rrca
 and 192
 or e
 ld e,a
 ld a,(CT)
 call history_sq64
 ld d,a
 ld a,(CP)
 rlca
 rlca
 rlca
 rlca
 and 64
 or d
 ld d,a
 ret
; HL packed pointer preserved, E=from88,D=to88,B=promotion; AF/C clobbered.
m_decode:
 ld a,(hl)
 rlca
 rlca
 and 3
 ld b,a
 ld a,(hl)
 call m_square88
 ld e,a
 inc hl
 ld a,(hl)
 and 64
 rrca
 rrca
 rrca
 rrca
 or b
 ld b,a
 ld a,(hl)
 call m_square88
 ld d,a
 dec hl
 ret
m_square88:
 and 63
 ld c,a
 add a,a
 xor c
 and 112
 xor c
 and 119
 ret
; Decode one legal buffer entry into unchanged public move triple.
m_load:
 call m_decode
 ld (CF),de
 ld a,b
 ld (CP),a
 ret
; Packed-list wrapper: leave the old s_logit/s_direction triple ABI intact.
; s_mp restored; signed HL result, original search scratch lifetimes unchanged.
m_logit:
 ld hl,(s_mp)
 push hl
 call m_load
 ld hl,CF
 ld (s_mp),hl
 call s_logit
 ex (sp),hl
 ld (s_mp),hl
 pop hl
 ret
