; Native orthodox 0x88 Z80 rules. No ROM calls.
CF: EQU 0x6802
CT: EQU 0x6803
CP: EQU 0x6804
CS: EQU 0x6805
CR: EQU 0x6806
CE: EQU 0x6807
CH: EQU 0x6808
CW: EQU 0x6809
CB: EQU 0x680A
CK: EQU 0x680B
CN: EQU 0x680C
CI: EQU 0x680E
CU: EQU 0x6830
GF: EQU 0x6831
GT: EQU 0x6832
GP: EQU 0x6833
AT: EQU 0x6834
AC: EQU 0x6835
AS: EQU 0x6836
GX: EQU 0x6837
GY: EQU 0x6838
DX: EQU 0x6839
DY: EQU 0x683A
AX: EQU 0x683B
AY: EQU 0x683C
DIR: EQU 0x683D
REQ: EQU 0x683E
HC: EQU 0x683F
HS: EQU 0x6840
HE: EQU 0x6841
HBASE: EQU 0x6E00
HWORK: EQU 0x6E40
HLOG: EQU 0x6E80
; Persistent game/UI state; outside the 150-pair reversible log.
GAME_UNDO: EQU 0x6FAC
GAME_HISTORY: EQU 0x6FBC ; HC,HS,HE before last real commit
GAME_VALID: EQU 0x6FBF
GAME_MOVES: EQU 0x6FC0 ; six newest-first triples through 0x6FD1; promotion low3/capture bit7
GAME_EVICT: EQU 0x6FDA
GAME_COUNT: EQU 0x6FD7
GAME_OLDCOUNT: EQU 0x6FD8
GAME_RESULT: EQU 0x6FD9 ; pre-commit adjudication, independent of later HUMAN changes
GAME_NUMBER: EQU 0x6FD3 ; unsigned fullmove number, modulo 65536, initially 1
GAME_OLDNUMBER: EQU 0x6FD5 ; exact pre-commit number for one-halfmove undo
HUMAN: EQU 0x682F ; assigned human color, not current side

core_init:
 ld hl,0x6800
 ld de,0x6801
 ld bc,127
 ld (hl),0
 ldir
 ld b,1
 call core_start_board
 ld a,15
 ld (CR),a
 ld a,255
 ld (CE),a
 ld (0x6823),a
 ld a,4
 ld (CW),a
 ld a,116
 ld (CB),a
 ; INIT owns all persistent tail bytes, independently of HC/root generation.
 ld hl,GAME_UNDO
 ld de,GAME_UNDO+1
 ld bc,51
 ld (hl),0
 ldir
 ld a,1
 ld (GAME_NUMBER),a
 jp history_reset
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
 jr z,book_back_white
 cp 0x70
 jr z,book_back_black
 cp 0x10
 jr z,book_pawn_white
 cp 0x60
 jr nz,book_compare
 ld c,9
 jr book_compare
book_pawn_white:
 inc c
 jr book_compare
book_back_black:
 ld c,8
book_back_white:
 ld a,e
 and 7
 ld hl,core_back
 add a,l
 ld l,a
 jr nc,core_start_no_carry
 inc h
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
 xor a
 ret

; D source, E destination, A piece. Attack geometry, no color test.
core_geom:
 and 7
 ld b,a
 ld a,e
 and 7
 ld c,a
 ld a,d
 and 7
 ld h,a
 ld a,c
 sub h
 ld (DX),a
 call core_abs
 ld (AX),a
 ld h,a
 ld a,e
 and 0x70
 ld c,a
 ld a,d
 and 0x70
 ld l,a
 ld a,c
 sub l
 sra a
 sra a
 sra a
 sra a
 ld (DY),a
 call core_abs
 ld (AY),a
 ld l,a
 ld a,b
 cp 1
 jr z,core_geom_pawn
 cp 2
 jr z,core_geom_knight
 cp 6
 jr z,core_geom_king
 ld a,h
 ld c,a
 ld a,l
 cp c
 jr z,core_geom_diag
 ld a,b
 cp 3
 jr z,core_no
 ld a,c
 or a
 jr z,core_geom_ray
 ld a,l
 or a
 jr nz,core_no
 jr core_geom_ray
core_geom_diag:
 ld a,b
 cp 4
 jr z,core_no
core_geom_ray:
 ld a,(DX)
 call core_sign
 ld c,a
 ld a,(DY)
 call core_sign
 add a,a
 add a,a
 add a,a
 add a,a
 add a,c
 ld c,a
 ld a,d
core_ray:
 add a,c
 cp e
 jr z,core_yes
 ld l,a
 set 7,l
 ld h,0x68
 push af
 ld a,(hl)
 or a
 jr nz,core_ray_blocked
 pop af
 jr core_ray
core_ray_blocked:
 pop af
core_no:
 xor a
 ret
core_yes:
 ld a,1
 or a
 ret
core_geom_king:
 ld a,h
 cp 2
 jr nc,core_no
 ld c,a
 ld a,l
 cp 2
 jr nc,core_no
 or c
 ret
core_geom_knight:
 ld a,h
 or a
 jr z,core_no
 ld c,a
 ld a,l
 or a
 jr z,core_no
 add a,c
 cp 3
 jr z,core_yes
 jr core_no
core_geom_pawn:
 ld a,h
 cp 1
 jr nz,core_no
 ld l,d
 set 7,l
 ld h,0x68
 bit 3,(hl)
 ld a,(DY)
 jr z,core_geom_wp
 neg
core_geom_wp:
 cp 1
 jr z,core_yes
 jr core_no
core_abs:
 or a
 ret p
 neg
 ret
core_sign:
 or a
 ret z
 ld a,1
 ret p
 ld a,255
 ret

; A target C attacking side. A=0/1, ordinary registers clobbered.
is_attacked:
 ld (AT),a
 ld a,c
 ld (AC),a
 xor a
 ld (AS),a
core_attack_loop:
 ld a,(AS)
 ld l,a
 set 7,l
 ld h,0x68
 ld a,(hl)
 or a
 jr z,core_attack_next
 ld b,a
 and 8
 ld c,a
 ld a,(AC)
 cp c
 jr nz,core_attack_next
 ld a,(AS)
 ld d,a
 ld a,(AT)
 ld e,a
 cp d
 jr z,core_attack_next
 ld a,b
 call core_geom
 or a
 jr nz,core_yes
core_attack_next:
 ld a,(AS)
 call core_next_square
 ld (AS),a
 cp 128
 jr c,core_attack_loop
 xor a
 ret
core_next_square:
 inc a
 bit 3,a
 ret z
 add a,8
 ret

core_undo_ptr:
 ld a,(CU)
core_undo_index:
 ld l,a
 ld h,0
 ld de,0x6C00
core_node_scaled:
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,de
 push hl
 pop IY
 ret
make_move:
 call core_undo_ptr
 ld a,(CU)
 inc a
 ld (CU),a
 ld a,(CF)
 ld (IY+0),a
 ld l,a
 set 7,l
 ld h,0x68
 ld a,(hl)
 ld (IY+2),a
 ld (hl),0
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
 inc de
 inc de
 inc de
 inc de
 inc de
 inc de
 inc de
 ldir
 ld a,(CI)
 ld (IY+13),a
 ld a,(0x6823)
 ld (IY+14),a
 ld a,(CK)
 ld (IY+15),a
 xor a
 ld (CI),a
 ld a,255
 ld (CE),a
 ld (0x6823),a
 ld a,(CH)
 cp 150
 jr nc,core_make_hm
 inc a
 ld (CH),a
core_make_hm:
 ld a,(IY+3)
 or a
 call nz,core_irrev
 ld a,(IY+2)
 and 7
 cp 1
 jr nz,core_make_nonpawn
 call core_irrev
 ld a,(IY+1)
 sub (IY+0)
 cp 32
 jr z,core_make_ep_set
 cp 224
 jr nz,core_make_ep_capture
core_make_ep_set:
 ld a,(IY+0)
 add a,(IY+1)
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
 ld l,a
 set 7,l
 ld h,0x68
 ld a,(hl)
 ld (IY+3),a
 ld (hl),0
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
 ld h,0x68
 ld (hl),a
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
 ld a,(IY+1)
 sub (IY+0)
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
 ld h,0x68
 ld b,(hl)
 ld (hl),0
 ld l,a
 set 7,l
 ld (hl),b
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
 ld a,(CR)
 and b
 ld (CR),a
 ret
unmake_move:
 ld a,(CU)
 dec a
 ld (CU),a
 call core_undo_ptr
 ld l,(IY+1)
 set 7,l
 ld h,0x68
 ld (hl),0
 ld l,(IY+0)
 set 7,l
 ld a,(IY+2)
 ld (hl),a
 ld l,(IY+4)
 set 7,l
 ld a,(IY+3)
 ld (hl),a
 ld a,(IY+5)
 cp 255
 jr z,core_unmake_meta
 ld l,(IY+6)
 set 7,l
 ld a,(hl)
 ld (hl),0
 ld l,(IY+5)
 set 7,l
 ld (hl),a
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
 ld (0x6823),a
 ld a,(IY+15)
 ld (CK),a
 ret

root_gen:
 ld hl,(CF)
 push hl
 ld a,(CP)
 push af
 xor a
 ld (CN),a
 ld (CN+1),a
 ld (GF),a
 ld a,255
 ld (0x6823),a
core_gen_from:
 ld a,(GF)
 ld l,a
 set 7,l
 ld h,0x68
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
 xor a
 ld (GT),a
core_gen_to:
 ld a,(GT)
 ld e,a
 ld l,a
 set 7,l
 ld h,0x68
 ld a,(GF)
 ld d,a
 cp e
 jp z,core_gen_nextto
 ld a,(hl)
 or a
 jr z,core_gen_empty
 ld b,a
 and 7
 cp 6
 jp z,core_gen_nextto
 ld a,b
 and 8
 ld c,a
 ld a,(CS)
 cp c
 jp z,core_gen_nextto
core_gen_empty:
 ld a,(GP)
 and 7
 cp 1
 jr z,core_gen_pawn
 cp 6
 jr nz,core_gen_geometry
 ld a,e
 sub d
 cp 2
 jp z,core_gen_castle
 cp 254
 jp z,core_gen_castle
core_gen_geometry:
 ld a,(GP)
 call core_geom
 or a
 jp z,core_gen_nextto
 jr core_gen_candidate
core_gen_pawn:
 ld a,(GP)
 bit 3,a
 ld b,16
 jr z,core_gen_pdir
 ld b,240
core_gen_pdir:
 ld a,e
 sub d
 cp b
 jr z,core_gen_pforward
 ld c,a
 ld a,b
 add a,a
 cp c
 jr z,core_gen_pdouble
 ld a,(hl)
 or a
 jr nz,core_gen_pcapture
 ld a,(CE)
 cp e
 jp nz,core_gen_nextto
core_gen_pcapture:
 jr core_gen_geometry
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
 jp nz,core_gen_nextto
 ld a,d
 add a,b
 ld l,a
 set 7,l
 ld a,(hl)
 or a
 jp nz,core_gen_nextto
 ld l,e
 set 7,l
core_gen_pforward:
 ld a,(hl)
 or a
 jp nz,core_gen_nextto
core_gen_candidate:
 xor a
 ld (CP),a
 ld a,(GP)
 and 7
 cp 1
 jr nz,core_gen_probe
 ld a,(GT)
 and 0x70
 jr z,core_gen_promotion
 cp 0x70
 jr nz,core_gen_probe
core_gen_promotion:
 ld a,2
 ld (CP),a
core_gen_probe:
 ld a,(GF)
 ld (CF),a
 ld a,(GT)
 ld (CT),a
 call make_move
 ld a,(CS)
 ld c,a
 xor 8
 ld a,(CW)
 jr z,core_gen_king
 ld a,(CB)
core_gen_king:
 call is_attacked
 push af
 call unmake_move
 pop af
 or a
 jr nz,core_gen_promonext
 ld hl,(CN)
 push hl
 add hl,hl
 pop de
 add hl,de
 ld de,MOVES
 add hl,de
 ld a,(GF)
 ld (hl),a
 inc hl
 ld a,(GT)
 ld (hl),a
 inc hl
 ld a,(CP)
 ld (hl),a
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
 ld (0x6823),a
core_gen_promonext:
 ld a,(CP)
 or a
 jr z,core_gen_nextto
 inc a
 ld (CP),a
 cp 6
 jr c,core_gen_probe
core_gen_nextto:
 ld a,(GT)
 call core_next_square
 ld (GT),a
 cp 128
 jp c,core_gen_to
core_gen_nextfrom:
 ld a,(GF)
 call core_next_square
 ld (GF),a
 cp 128
 jp c,core_gen_from
 ld a,(CS)
 xor 8
 ld c,a
 ld a,(CS)
 or a
 ld a,(CW)
 jr z,core_gen_check
 ld a,(CB)
core_gen_check:
 call is_attacked
 ld (CK),a
 ld a,(CU)
 or a
 jr nz,core_gen_history
 ld a,(HC)
 or a
 jr nz,core_gen_history
 ld a,(0x6823)
 ld (HE),a
core_gen_history:
 call history_count
 call core_terminal
 pop af
 ld (CP),a
 pop hl
 ld (CF),hl
 ret
core_gen_castle:
 call core_castle
 or a
 jr z,core_gen_nextto
 jp core_gen_candidate

core_castle:
 ld a,d
 and 7
 cp 4
 jp nz,core_no
 ld a,(CS)
 or a
 ld a,4
 jr z,core_castle_home
 ld a,116
core_castle_home:
 cp d
 jp nz,core_no
 ld a,e
 cp d
 ld b,2
 ld c,1
 jr nc,core_castle_dir
 ld b,1
 ld c,255
core_castle_dir:
 ld a,(CS)
 or a
 jr z,core_castle_right
 sla b
 sla b
core_castle_right:
 ld a,(CR)
 and b
 jp z,core_no
 ld a,c
 ld (DIR),a
 ld a,d
 add a,c
 ld l,a
 set 7,l
 ld h,0x68
 ld a,(hl)
 or a
 jp nz,core_no
 ld l,e
 set 7,l
 ld a,(hl)
 or a
 jp nz,core_no
 ld a,c
 cp 255
 jr nz,core_castle_rook_k
 ld a,d
 sub 3
 ld l,a
 set 7,l
 ld a,(hl)
 or a
 jp nz,core_no
 dec l
 jr core_castle_rook_check
core_castle_rook_k:
 ld a,d
 add a,3
 ld l,a
 set 7,l
core_castle_rook_check:
 ld a,(CS)
 or 4
 cp (hl)
 jp nz,core_no
 push de
 ld a,(CS)
 xor 8
 ld c,a
 ld a,d
 call is_attacked
 pop de
 or a
 jp nz,core_no
 ; Remove king while testing transit, avoiding discovered attacks.
 ld l,d
 set 7,l
 ld h,0x68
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
 push af
 ld l,d
 set 7,l
 ld h,0x68
 ld (hl),b
 pop af
 or a
 jp nz,core_no
 jp core_yes

core_terminal:
 xor a
 ld (0x6801),a
 ld (0x6821),a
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
 ld (0x6801),a
 ret
core_terminal_draws:
 ld a,(CH)
 cp 150
 jr nc,core_draw
 ld a,(0x6822)
 cp 5
 jr nc,core_draw
 call core_dead
 or a
 jr nz,core_draw
 ld a,(CH)
 cp 100
 jr nc,core_claimable
 ld a,(0x6822)
 cp 3
 ret c
core_claimable:
 ld a,1
 ld (0x6821),a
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
 ld (0x6801),a
 ret
; K/K, K minor/K, bishops exclusively on one square color.
core_dead:
 ld b,0
 ld c,255
 ld d,0
 ld e,0
core_dead_loop:
 ld l,e
 set 7,l
 ld h,0x68
 ld a,(hl)
 and 7
 jr z,core_dead_next
 cp 6
 jr z,core_dead_next
 cp 2
 jr z,core_dead_knight
 cp 3
 jp nz,core_no
 inc b
 ld a,e
 ld h,a
 rrca
 rrca
 rrca
 rrca
 xor h
 and 1
 cp c
 jr z,core_dead_next
 bit 7,c
 jp z,core_no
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
 jp c,core_yes
 ld a,d
 or a
 jp z,core_yes
 jp core_no

core_try:
 ; Preserve actual adjudication before legal generation can apply claim policy.
 ; Rejected-input/error status is not a terminal game result.
 ld a,(0x6801)
 cp 4
 jr c,core_try_save_result
 xor a
core_try_save_result:
 push af
 call root_gen
 ld hl,MOVES
 ld bc,(CN)
core_try_loop:
 ld a,b
 or c
 jr z,core_try_illegal
 push bc
 push hl
 ld de,CF
 ld b,3
core_try_compare:
 ld a,(de)
 cp (hl)
 jr nz,core_try_compared
 inc de
 inc hl
 djnz core_try_compare
core_try_compared:
 pop hl
 jr z,core_try_found
core_try_skip:
 inc hl
 inc hl
 inc hl
 pop bc
 dec bc
 jr core_try_loop
core_try_found:
 pop bc
 pop af
 ld (GAME_RESULT),a
 ld hl,HC
 ld de,GAME_HISTORY
 ld bc,3
 ldir
 call make_move
 ; Save the actual move BEFORE history_commit and root_gen legality probes.
 ld hl,0x6C00
 ld de,GAME_UNDO
 ld bc,16
 ldir
 ld a,1
 ld (GAME_VALID),a
 call core_record_move
 call history_commit
 xor a
 ld (CU),a
 ld a,(0x680F)
 ld (REQ),a
 xor a
 ld (0x680F),a
 call root_gen
 ld a,(REQ)
 or a
 ret z
core_claim_test:
 ld a,(CH)
 cp 100
 jp nc,core_draw
 ld a,(0x6822)
 cp 3
 jp nc,core_draw
 ret
core_try_illegal:
 pop af
core_illegal:
 xor a
 ld (0x680F),a
 ld a,4
 ld (0x6801),a
 ret
core_claim:
 call root_gen
 call core_claim_test
 jr c,core_illegal ; both rejected comparisons retain carry; core_draw clears it
 ret

; Display history only changes on successful real commits, never make_move.
core_record_move:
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
 ld bc,15
 lddr
 ld hl,CF
 ld de,GAME_MOVES
 ld bc,3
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
 ld a,(GAME_VALID)
 or a
 jr z,core_illegal
 xor a
 ld (GAME_VALID),a
 ld (0x680F),a
 ld (0x6870),a ; invalidate NN cache after changing the position
 ld hl,GAME_UNDO
 ld de,0x6C00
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
core_undo_history:
 or a
 jr z,core_undo_ready
 dec a
 ld (GY),a
 ld l,a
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
 ld h,0x6E
 ld a,(hl)
 ld (hl),0
 ld l,e
 ld (hl),a
 ld a,(GY)
 jr core_undo_history
core_undo_ready:
 ld hl,GAME_MOVES+3
 ld de,GAME_MOVES
 ld bc,15
 ldir
 ld hl,GAME_EVICT
 ld bc,3
 ldir
 ld a,(GAME_OLDCOUNT)
 ld (GAME_COUNT),a
 ld hl,(GAME_OLDNUMBER)
 ld (GAME_NUMBER),hl
 call root_gen
 ; Undo restores the previous adjudication; it must not make a new claim
 ; just because X changed the human assignment after the committed move.
 ld a,(GAME_RESULT)
 ld (0x6801),a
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
 ld a,(HC)
 inc a
 ld (HC),a
 ret
history_count:
 ld a,1
 ld (0x6822),a
 ld a,(CU)
 or a
 jr z,history_real
 ld a,(0x682A)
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
 ld a,(0x6823)
 cp b
 jr nz,history_advance
 jr history_compare_position
history_compare_ep_none:
 ld a,(0x6823)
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
 ld h,0x6E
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
 ld a,(0x6822)
 dec a
 jr nz,history_store
 inc a
history_store:
 ld (0x6822),a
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
 ld (0x6825),a
 ld a,(CI)
 ld (0x6826),a
 ld hl,BOARD
 ld de,HWORK
 ld b,8
 call history_copy_row
history_path_loop:
 ld a,(0x6826)
 or a
 ret nz
 ld a,(0x6825)
 dec a
 ld (0x6825),a
 ; Root is counted exactly once by the real-history replay, not here.
 jp z,history_real
 call core_undo_index
 ld a,(IY+1)
 call history_sq64
 ld l,a
 set 6,l
 ld h,0x6E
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
 ld a,(0x6823)
 cp b
 jr nz,history_path_next
 call history_compare
 call z,history_increment
history_path_next:
 ld a,(IY+13)
 ld (0x6826),a
 jr history_path_loop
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
 ld a,(0x6822)
 inc a
 ld (0x6822),a
 ret
core_end:

