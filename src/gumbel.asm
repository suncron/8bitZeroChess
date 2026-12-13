; Compact root-only Gumbel sequential halving. Interior policy remains PUCT.
; All eight records are frozen node-index / signed16 noisy logit triples.
; Visits within a round are a mask; all active children share completed rounds.
G_BASE: EQU GUMBEL_SCRATCH
g_mask: EQU G_BASE+24
g_active: EQU G_BASE+25
g_choice: EQU G_BASE+26
g_eligible: EQU G_BASE+27
g_mode: EQU G_BASE+28
g_keep: EQU G_BASE+29
g_left: EQU G_BASE+32
g_extra: EQU G_BASE+33
g_rng: EQU G_BASE+30
g_n: EQU G_BASE+34
g_ready: EQU g_n
g_count: EQU G_BASE+35
g_ptr: EQU G_BASE+36
g_score: EQU G_BASE+38
g_seed:
    LD (g_rng),HL
    RET
g_reset:
    LD HL,1
    CALL g_seed
g_begin:
    XOR A
    LD (g_n),A
    RET
g_random:
    LD HL,(g_rng)
    LD A,H
    OR L
    JR NZ,g_random_nonzero
    INC HL
g_random_nonzero:
    SRL H
    RR L
    JR NC,g_random_store
    LD A,H
    XOR 0xB4
    LD H,A
g_random_store:
    LD (g_rng),HL
    LD A,H
    AND 63
    RET
g_init:
    LD HL,0x0101
    LD (g_left),HL ; consecutive g_left/g_extra bytes
    XOR A
    LD (g_mask),A
    LD A,8
    LD (g_n),A
    ; Empty scores are -1024, strictly below any legal noisy logit.
    LD HL,G_BASE+1
    LD DE,3
    LD B,8
g_empty:
    LD (HL),0
    INC HL
    LD (HL),252
    DEC HL
    ADD HL,DE
    DJNZ g_empty
    CALL root_gen
    CALL nn_evaluate_search
    LD A,(TREE+3)
    LD L,A
    LD H,0
    LD (s_iter),HL
g_init_loop:
    LD HL,(s_iter)
    LD A,L
    OR A
    JR Z,g_init_done
    CALL s_node
    LD DE,s_api+2
    CALL p_move
    LD HL,s_api+2
    LD (s_mp),HL
    CALL s_logit
    PUSH HL
    CALL g_random
    LD E,A
    LD D,0
    LD HL,g_noise
    ADD HL,DE
    CALL s_signed
    POP DE
    ADD HL,DE
    LD (s_score),HL
    LD A,255
    LD (g_eligible),A
    XOR A
    CALL g_best
    LD HL,(s_score)
    CALL n_neg
    LD DE,(g_score)
    CALL s_compare
    JR NC,g_offer_next
g_offer_write:
    LD HL,(s_iter)
    LD (IY+0),L
    LD HL,(s_score)
    LD (IY+1),L
    LD (IY+2),H
g_offer_next:
    LD HL,(s_iter)
    CALL s_node
    LD L,(IY+4)
    LD H,0
    LD (s_iter),HL
    JR g_init_loop
g_init_done:
    LD A,(s_api+12)
    CP 8
    JR C,g_sample_count
    LD A,8
g_sample_count:
    LD (g_n),A
    LD (g_count),A
    LD B,A
    LD A,1
g_fullmask:
    ADD A,A
    DJNZ g_fullmask
    DEC A
    LD (g_active),A
g_initialised:
    RET
g_evaluate:
    PUSH BC
    PUSH IY
    LD L,(IY+0)
    CALL s_node_l
    LD HL,TREE+11
    CALL s_signed
    LD (s_fpu),HL
    CALL s_qvalue
    POP IY
    LD E,(IY+1)
    LD D,(IY+2)
    ADD HL,DE
    POP BC
    RET
; A=0: minimum frozen score; A=1: maximum completed score.
; Caller supplies g_eligible. Record order is stable throughout a tournament.
g_choose:
    LD (g_eligible),A
    LD A,1
g_best:
    LD (g_mode),A
    LD HL,-1024
    LD (g_score),HL
    LD A,(g_n)
    LD B,A
    LD C,1
    LD IY,G_BASE
g_best_loop:
    LD A,(g_eligible)
    AND C
    JR Z,g_best_next
    LD A,(g_mode)
    OR A
    JR Z,g_frozen
    CALL g_evaluate
    JR g_compare
g_frozen:
    LD L,(IY+1)
    LD H,(IY+2)
    CALL n_neg
g_compare:
    LD DE,(g_score)
    OR A
    SBC HL,DE
    JR Z,g_best_next
    JP M,g_best_next
    ADD HL,DE
    LD (g_score),HL
    LD (g_ptr),IY
    LD A,C
    LD (g_choice),A
g_best_next:
    LD DE,3
    ADD IY,DE
    SLA C
    DJNZ g_best_loop
    LD IY,(g_ptr)
    RET
g_select:
    LD A,(g_n)
    OR A
    CALL Z,g_init
g_select_again:
    LD A,(g_mask)
    LD HL,g_active
    CP (HL)
    JR NZ,g_allocate
    XOR A
    LD (g_mask),A
    LD HL,g_left
    DEC (HL)
    JR NZ,g_allocate
    LD A,(g_count)
    CP 3
    JR C,g_restart_tournament
    SRL A
    LD (g_count),A
    LD B,A
    XOR A
    LD (g_keep),A
g_promote_loop:
    PUSH BC
    LD A,(g_keep)
    CPL
    LD HL,g_active
    AND (HL)
    CALL g_choose
    LD A,(g_choice)
    LD HL,g_keep
    OR (HL)
    LD (HL),A
    POP BC
    DJNZ g_promote_loop
    LD (g_active),A
    LD HL,g_extra
    SLA (HL)
    LD A,(HL)
    LD (g_left),A
    JR g_allocate
g_restart_tournament:
    CALL g_init
g_allocate:
    LD A,(g_mask)
    CPL
    LD HL,g_active
    AND (HL)
    CALL g_choose
    LD A,(g_choice)
    LD HL,g_mask
    OR (HL)
g_selected_counted:
    LD (HL),A
g_selected_node:
    LD L,(IY+0)
    LD H,0
    LD (s_best),HL
    JP s_node
g_final:
    LD A,(TREE+3)
    OR A
    RET Z
    LD IY,TREE
    CALL p_proof
    OR A
    JP NZ,s_bestroot
    LD A,(g_n)
    OR A
    CALL Z,g_init
    LD A,(g_mask)
    OR A
    JR NZ,g_final_mask
    LD A,(g_active)
g_final_mask:
    CALL g_choose
    CALL rp_final
    JP s_root_proof_move ; shared move-output tail
g_noise:
    DEFB -25,-21,-19,-17,-16,-14,-13,-12,-11,-10,-9,-9,-8,-7,-6,-6
    DEFB -5,-4,-3,-3,-2,-1,-1,0,1,1,2,3,3,4,5,6
    DEFB 6,7,8,8,9,10,11,12,13,13,14,15,16,17,18,19
    DEFB 21,22,23,24,26,28,29,31,33,36,39,42,46,52,60,78
gumbel_end: