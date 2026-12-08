; Exact ZPV1 sparse integer inference. No ROM calls; MODEL supplied by parent.
; All private mutable state is in NN_SCRATCH/SEARCH_SCRATCH, never code.
s_api: EQU 0x6800
s_board: EQU 0x6880
s_moves: EQU 0x6900
s_out: EQU 0x6D00
s_hidden: EQU 0x6D85
n_acc: EQU 0x6FE0
n_sq: EQU 0x6FE8
n_op: EQU 0x6FE9
n_count: EQU 0x6FEB
n_hp: EQU 0x6FEC
; Board accumulator cache: 32 packed squares, eight UNCLIPPED bytes.
; Metadata is reapplied exactly after copying the board-only cache.
n_cache: EQU s_api+72
n_raw: EQU s_api+104
n_valid: EQU s_api+112
n_mode: EQU s_api+113
n_bias: EQU 0x6FEE ; output-phase alias after input-delta scratch is dead
n_remove: EQU 0x6FEE
n_new: EQU 0x6FEF
video_tree_iy:
nn_evaluate:
    XOR A
    LD (n_valid),A
    LD (n_mode),A
    JR n_begin
nn_evaluate_search:
    LD A,1
    LD (n_mode),A
n_mask: EQU 0x6FF0
n_begin:
    LD HL,(s_api+24)
    INC HL
    LD (s_api+24),HL
    LD HL,s_out
    LD (s_api+28),HL
    LD A,(n_valid)
    OR A
    JP NZ,n_cached
    LD HL,MODEL
    LD DE,n_header
    LD B,16
n_vhead:
    LD A,(DE)
    CP (HL)
    JP NZ,n_error
    INC HL
    INC DE
    DJNZ n_vhead
    ; Reject all invalid ternary encodings, including inactive features.
    LD DE,784
n_vw1:
    LD A,(HL)
    LD B,A
    RRCA
    AND B
    AND 85 ; detects any aligned ternary pair 11, including inactive features
    JP NZ,n_error
    INC HL
    DEC DE
    LD A,D
    OR E
    JR NZ,n_vw1
    LD B,4
n_vb1:
    LD A,(HL)
    ADD A,64
    CP 129
    JP NC,n_error
    INC HL
    DJNZ n_vb1
    LD BC,532
n_vw2:
    LD A,(HL)
    ADD A,31
    CP 63
    JP NC,n_error
    INC HL
    DEC BC
    LD A,B
    OR C
    JR NZ,n_vw2
    LD B,133
n_vb2:
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    PUSH HL
    EX DE,HL
    BIT 7,H
    CALL NZ,n_neg
    LD DE,4097
    OR A
    SBC HL,DE
    POP HL
    JP NC,n_error
    DJNZ n_vb2
    LD DE,n_lut
    LD B,83
n_vlut:
    LD A,(DE)
    CP (HL)
    JP NZ,n_error
    INC DE
    INC HL
    DJNZ n_vlut
    LD B,173
n_vones:
    LD A,(HL)
    CP 1
    JP NZ,n_error
    INC HL
    DJNZ n_vones
    XOR A
    LD HL,n_cache
    LD (HL),A
    LD DE,n_cache+1
    LD BC,31
    LDIR
    ; Signed16 hidden accumulators, seeded by signed8 biases.
    LD HL,MODEL+800
    LD DE,n_acc
    LD B,4
n_seed:
    LD A,(HL)
    INC HL
    LD (DE),A
    INC DE
    ADD A,A
    SBC A,A
    LD (DE),A
    INC DE
    DJNZ n_seed
    JR n_boardstart
n_cached:
    LD HL,n_raw
    LD DE,n_acc
    LD BC,8
    LDIR
n_boardstart:
    XOR A
    LD (n_sq),A
n_boardloop:
    ; Compact square index maps to 0x88 board and packed snapshot.
    LD A,(n_sq)
    AND 56
    ADD A,A
    LD E,A
    LD A,(n_sq)
    AND 7
    OR E
    OR 128
    LD E,A
    LD D,0x68
    LD A,(DE)
    LD (n_new),A
    LD A,(n_sq)
    SRL A
    LD E,A
    LD D,0
    LD HL,n_cache
    ADD HL,DE
    LD B,(HL)
    LD A,(n_sq)
    RRCA
    LD A,B
    JR NC,n_lowpiece
    RRCA
    RRCA
    RRCA
    RRCA
n_lowpiece:
    AND 15
    LD C,A
    LD A,(n_new)
    CP C
    JR Z,n_boardnext
    LD A,(n_sq)
    RRCA
    LD A,(n_new)
    JR NC,n_writelow
    RLCA
    RLCA
    RLCA
    RLCA
    LD D,A
    LD A,B
    AND 15
    JR n_writepiece
n_writelow:
    LD D,A
    LD A,B
    AND 240
n_writepiece:
    OR D
    LD (HL),A
    LD A,1
    LD (n_remove),A
    LD A,C
    CALL n_piecefeature
    XOR A
    LD (n_remove),A
    LD A,(n_new)
    CALL n_piecefeature
n_boardnext:
    LD A,(n_sq)
    INC A
    LD (n_sq),A
    CP 64
    JR NZ,n_boardloop
    LD HL,n_acc
    LD DE,n_raw
    LD BC,8
    LDIR
    LD A,1
    LD (n_valid),A
    XOR A
    LD (n_remove),A
    LD HL,MODEL+16+768
    LD A,(s_api+5)
    OR A
    CALL NZ,n_feature
    INC HL
    LD A,(s_api+6)
    LD B,4
n_rights:
    RRA
    PUSH AF
    CALL C,n_feature
    POP AF
    INC HL
    DJNZ n_rights
    LD A,(s_api+35)
    CP 255
    JR Z,n_epdone
    AND 7
    LD E,A
    LD D,0
    ADD HL,DE
    CALL n_feature
n_epdone:
    LD HL,MODEL+16+781
    LD A,(s_api+8)
    CP 100
    CALL NC,n_feature
    INC HL
    LD A,(s_api+8)
    CP 150
    CALL NC,n_feature
    INC HL
    LD A,(s_api+34)
    CP 3
    CALL NC,n_feature
    LD HL,n_acc
    LD DE,s_hidden
    LD B,4
n_cliphidden:
    LD C,(HL)
    INC HL
    LD A,(HL)
    INC HL
    ADD A,A ; carry=negative, Z=zero high byte (negative128 exits first)
    JR C,n_hzero
    LD A,C
    JR NZ,n_hmax
    CP 32
    JR C,n_hstore
n_hmax:
    LD A,31
    JR n_hstore
n_hzero:
    XOR A
n_hstore:
    LD (DE),A
    INC DE
    DJNZ n_cliphidden
    LD A,(n_mode)
    OR A
    CALL NZ,n_buildmask
    LD IY,MODEL+804
    LD HL,MODEL+1336
    LD (n_bias),HL
    LD HL,s_out
    LD (n_op),HL
    LD A,133
    LD (n_count),A
n_output:
    LD A,(n_mode)
    OR A
    JR Z,n_dotstart
    LD A,(n_count)
    CP 6
    JR C,n_dotstart
    LD B,A
    LD A,133
    SUB B
    LD C,A
    AND 7
    INC A
    LD B,A
    LD A,C
    RRCA
    RRCA
    RRCA
    AND 15
    LD E,A
    LD D,0
    LD HL,n_mask
    ADD HL,DE
    LD A,(HL)
n_masktest:
    RRCA
    DJNZ n_masktest
    JR C,n_dotstart
    LD DE,4
    ADD IY,DE
    LD HL,(n_bias)
    INC HL
    INC HL
    LD (n_bias),HL
    LD HL,(n_op)
    INC HL
    LD (n_op),HL
    jr n_nextout
n_dotstart:
    LD HL,(n_bias)
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    LD (n_bias),HL
    LD HL,s_hidden
    LD (n_hp),HL
    EX DE,HL
    LD C,4
n_dot:
    LD A,(IY+0)
    INC IY
    LD E,A
    ADD A,A
    SBC A,A
    LD D,A
    PUSH HL
    LD HL,(n_hp)
    LD B,(HL)
    INC HL
    LD (n_hp),HL
    POP HL
    INC B
    JR n_mulcheck
n_mul:
    ADD HL,DE
n_mulcheck:
    DJNZ n_mul
    DEC C
    JR NZ,n_dot
    LD B,4
n_shift:
    SRA H
    RR L
    DJNZ n_shift
    BIT 7,H
    JR NZ,n_outnegative
    LD A,H
    OR A
    LD A,127
    JR NZ,n_outstore
    LD A,L
    CP 128
    JR C,n_outstore
    LD A,127
    JR n_outstore
n_outnegative:
    LD A,H
    CP 255
    LD A,129
    JR NZ,n_outstore
    LD A,L
    CP 129
    JR NC,n_outstore
    LD A,129
n_outstore:
    LD DE,(n_op)
    LD (DE),A
    INC DE
    LD (n_op),DE
n_nextout:
    LD A,(n_count)
    DEC A
    LD (n_count),A
    JP NZ,n_output
    LD A,(s_out+132)
    LD (s_api+21),A
    RET
n_error:
    LD A,5
    LD (s_api+1),A
    LD A,1
    LD (s_api+36),A
    RET
; Only legal from/to policy heads are consumed. All promotion/value heads
; remain exact, and the public diagnostic bypasses this mask entirely.
n_buildmask:
    XOR A
    LD HL,n_mask
    LD DE,n_mask+1
    LD BC,15
    LD (HL),A
    LDIR
    LD HL,s_moves
    LD BC,(s_api+12)
n_maskmove:
    LD A,B
    OR C
    RET Z
    PUSH BC
    LD A,(HL)
    CALL n_square
    CALL n_mark
    INC HL
    LD A,(HL)
    CALL n_square
    ADD A,64
    CALL n_mark
    INC HL
    INC HL
    POP BC
    DEC BC
    JR n_maskmove
n_square: EQU history_sq64
n_mark:
    PUSH HL
    LD C,A
    AND 7
    INC A
    LD B,A
    LD A,128
n_markbit:
    RLCA
    DJNZ n_markbit
    LD B,A
    LD A,C
    RRCA
    RRCA
    RRCA
    AND 15
    LD E,A
    LD D,0
    LD HL,n_mask
    ADD HL,DE
    LD A,(HL)
    OR B
    LD (HL),A
    POP HL
    RET
; Apply a changed board piece, with signed removal before addition.
n_piecefeature:
    OR A
    RET Z
    LD C,A
    AND 7
    DEC A
    BIT 3,C
    JR Z,n_white
    ADD A,6
n_white:
    LD L,A
    LD H,0
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    LD A,(n_sq)
    LD E,A
    LD D,0
    ADD HL,DE
    LD DE,MODEL+16
    ADD HL,DE

; Add one active packed feature, preserving HL/BC/DE for sparse enumeration.
n_feature:
    PUSH HL
    PUSH BC
    PUSH DE
    LD C,(HL)
    LD A,(n_remove)
    OR A
    JR Z,n_fpositive
    ; Swap ternary +1/-1 lanes; 00 stays 00.
    LD A,C
    AND 85
    ADD A,A
    LD E,A
    LD A,C
    AND 170
    RRCA
    OR E
    LD C,A
n_fpositive:
    LD HL,n_acc
    LD B,4
n_floop:
    LD A,C
    AND 3
    LD E,(HL)
    INC HL
    LD D,(HL)
    CP 1
    JR NZ,n_fminus
    INC DE
n_fminus:
    CP 2
    JR NZ,n_fwrite
    DEC DE
n_fwrite:
    LD (HL),D
    DEC HL
    LD (HL),E
    INC HL
    INC HL
    SRL C
    SRL C
    DJNZ n_floop
    POP DE
    POP BC
    POP HL
    RET
n_neg:
    XOR A
    SUB L
    LD L,A
    SBC A,A
    SUB H
    LD H,A
    RET
n_header:
    ; ZPV1 version2: output132 is explicitly WHITE-relative.
    DEFB 90,80,86,49,2,4,16,3,133,0,0,4,31,0,0,0
n_lut:
    DEFB 255,240,225,211,199,187,175,165,155,145,136,128,120,113,106,100,94,88,83,78,73,69,64,61,57,53,50,47,44,42,39,37
    DEFB 35,32,30,29,27,25,24,22,21,20,18,17,16,15,14,14,13,12,11,11,10,9,9,8,8,7,7,6,6,6,5,5
    DEFB 5,4,4,4,4,3,3,3,3,3,2,2,2,2,2,2,2,2,2
search_nn_end:

    INCLUDE "search_v2_params.inc"
; Bounded PUCT. Nodes are allocated contiguously, links contain indices.
s_fpu: EQU s_api+39
s_rank: EQU s_api+41
s_path: EQU 0x6DC0
s_depth: EQU 0x6DE0
s_budget: EQU 0x6DE1
s_cur: EQU 0x6DE2
s_best: EQU 0x6DE4
s_score: EQU 0x6DE6
s_iter: EQU 0x6DE8
s_value: EQU 0x6DEA
s_bprior: EQU 0x6DEB
s_roottrip: EQU 0x6DEC
s_sqrt: EQU 0x6DEF
s_left: EQU 0x6DF0
s_max: EQU 0x6DF2
s_sum: EQU 0x6DF4
s_start: EQU 0x6DF6
s_mp: EQU 0x6DF8
s_count: EQU 0x6DFA
s_top: EQU 0x6DFC
s_tmp: EQU 0x6DFD
s_error: EQU 0x6DFF
mcts_search:
    LD A,S_V2_REPETITION
    LD (s_api+42),A
    XOR A
    LD (n_valid),A
    LD HL,s_api+2
    LD DE,s_roottrip
    LD BC,3
    LDIR
    LD A,(s_api+48)
    LD (s_top),A
    LD A,(s_api+16)
    LD L,A
    LD A,(s_api+71)
    LD H,A
    ; Full nonzero unsigned 16-bit simulation request; zero retains default32.
s_budgetvalid:
    LD A,H
    OR L
    JR NZ,s_budgetok
    LD L,32
s_budgetok:
    LD (s_api+126),HL
    LD A,L
    LD (s_budget),A
    IF S_V2_REPETITION
    ; Exact restoration of replay scratch, including arbitrary incoming bytes.
    ; 64 temporary stack bytes; no NN cache, offboard, or history-tail alias.
    LD HL,0x6E40
    LD B,32
s_historysave:
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    PUSH DE
    DJNZ s_historysave
    ENDIF
    XOR A
    LD (s_error),A
    LD (s_api+17),A
    LD (s_api+32),A
    LD HL,0
    LD (s_api+22),HL
    LD (s_api+24),HL
    LD (s_api+26),HL
    LD A,255
    LD (s_api+18),A
    LD (s_api+19),A
    XOR A
    LD (s_api+20),A
    LD HL,0x7000
    LD DE,0x7001
    LD BC,4095
    LD (HL),A
    LDIR
    LD HL,1
    LD (s_api+30),HL
    LD IY,0x7000
    LD (IY+3),255
    LD (IY+4),255
    LD (IY+5),255
    LD (IY+6),255
s_sim:
    XOR A
    LD (s_depth),A
    LD HL,0
    LD (s_cur),HL
    LD (s_path),HL
s_walk:
    CALL s_current
    IF S_V2_SOLVER
    LD A,(IY+15)
    OR A
    JR NZ,s_cached
    ENDIF
    BIT 1,(IY+13)
    JR NZ,s_cached
    BIT 0,(IY+13)
    JR Z,s_leaf
    LD A,(s_api+48)
    CP 15
    JR NC,s_leaf
    LD L,(IY+3)
    LD H,(IY+4)
    LD A,H
    CP 255
    JR Z,s_leaf
    CALL s_select
    LD HL,(s_best)
    LD (s_cur),HL
    CALL s_node
    PUSH IY
    POP HL
    LD DE,s_api+2
    LD BC,3
    LDIR
    CALL make_move
    LD A,(s_depth)
    INC A
    LD (s_depth),A
    LD C,A
    LD A,(s_api+32)
    CP C
    JR NC,s_depthok
    LD A,C
    LD (s_api+32),A
s_depthok:
    LD A,C
    ADD A,A
    LD E,A
    LD D,0
    LD HL,s_path
    ADD HL,DE
    LD DE,(s_cur)
    LD (HL),E
    INC HL
    LD (HL),D
    jr s_walk
s_cached:
    LD A,(IY+12)
    JR s_backstart
s_leaf:
    CALL root_gen
    LD A,(s_api+1)
    CP 5
    JP Z,s_abort
    OR A
    IF S_V2_SOLVER
    JR NZ,s_resultready
    ; Conservative decision policy: an available claim is a zero-valued,
    ; unproven leaf, never a globally forced draw/mate proof.
    LD A,(s_api+33)
    OR A
    JR Z,s_neural
    XOR A
    JR s_terminal
s_resultready:
    ELSE
    JR Z,s_neural
    ENDIF
    CP 1
    LD A,0
    JR NZ,s_terminal
    LD A,129
s_terminal:
    LD (s_value),A
    CALL s_current
    LD (IY+13),3
    LD (IY+12),A
    IF S_V2_SOLVER
    CP 129
    JR NZ,s_terminalunproven
    LD (IY+15),2
s_terminalunproven:
    ENDIF
    JR s_backup
s_neural:
    CALL nn_evaluate_search
    LD A,(s_api+1)
    CP 5
    JP Z,s_abort
    ; Public NN output/API21 stays raw WHITE. Convert once at consumption.
    LD A,(s_api+5)
    OR A
    LD A,(s_api+21)
    JR Z,s_white_consumed
    NEG
s_white_consumed:
    LD (s_value),A
    CALL s_current ; node-address arithmetic preserves A
    LD (IY+12),A
    LD A,(s_api+48)
    CP 15
    JR C,s_expandnow
    SET 3,(IY+13)
    LD A,(s_api+17)
    OR 8
    LD (s_api+17),A
    JR s_backup
s_expandnow:
    CALL s_expand
    JR s_backup
s_backstart:
    LD (s_value),A
s_backup:
    ; Recover each index from SEARCH_PATH, not from clobbered core registers.
    LD A,(s_depth)
    ADD A,A
    LD E,A
    LD D,0
    LD HL,s_path
    ADD HL,DE
    LD E,(HL)
    INC HL
    LD D,(HL)
    EX DE,HL
    CALL s_node
    IF S_V2_SOLVER
    CALL s_solve
    LD A,(IY+15)
    OR A
    JR Z,s_backunproven
    LD A,(IY+12)
    LD (s_value),A
s_backunproven:
    ENDIF
    LD L,(IY+7)
    LD H,(IY+8)
    INC HL
    LD (IY+7),L
    LD (IY+8),H
    LD A,(s_value)
    LD E,A
    ADD A,A
    SBC A,A
    LD D,A
    LD L,(IY+9)
    LD H,(IY+10)
    ADD HL,DE
    LD (IY+9),L
    LD (IY+10),H
    LD A,(IY+14)
    ADC A,D
    LD (IY+14),A
    LD A,(s_depth)
    OR A
    JR Z,s_simdone
    CALL unmake_move
    LD A,(s_value)
    NEG
    LD (s_value),A
    LD A,(s_depth)
    DEC A
    LD (s_depth),A
    JR s_backup
s_simdone:
    LD HL,(s_api+26)
    INC HL
    LD (s_api+26),HL
    LD DE,(s_api+126)
    OR A
    SBC HL,DE
    JP NZ,s_sim
    JR s_finish
s_abort:
    LD A,1
    LD (s_error),A
s_unwind:
    LD A,(s_depth)
    OR A
    JR Z,s_finish
    CALL unmake_move
    LD A,(s_depth)
    DEC A
    LD (s_depth),A
    JR s_unwind
s_finish:
    LD HL,(0x7007)
    LD (s_api+22),HL
    CALL s_bestroot
    CALL root_gen
    XOR A
    LD (s_api+42),A
    LD HL,s_roottrip
    LD DE,s_api+2
    LD BC,3
    LDIR
    IF S_V2_REPETITION
    LD HL,0x6E7F
    LD B,32
s_historyrestore:
    POP DE
    LD (HL),D
    DEC HL
    LD (HL),E
    DEC HL
    DJNZ s_historyrestore
    ENDIF
    LD A,(s_error)
    OR A
    RET Z
    LD A,5
    LD (s_api+1),A
    RET
s_current:
    LD HL,(s_cur)
s_node:
    LD DE,0x7000
    JP core_node_scaled
; Unsigned HL / DE => HL, truncating. All callers supply nonzero divisor.
s_div:
    LD BC,0
s_divloop:
    OR A
    SBC HL,DE
    JR C,s_divdone
    INC BC
    JR s_divloop
s_divdone:
    LD H,B
    LD L,C
    RET
; Unsigned A:HL / DE => HL; legal value means bound the quotient to127.
; High-zero magnitudes retain the faster original16-bit divider.
s_div24:
    OR A
    jr Z,s_div
    LD BC,0
s_div24loop:
    OR A
    SBC HL,DE
    SBC A,0
    JR C,s_divdone
    INC BC
    JR s_div24loop
; Signed comparison HL > DE, overflow-free; Z equal, C if HL<DE.
s_compare:
    LD A,H
    XOR 128
    LD B,A
    LD A,D
    XOR 128
    LD C,A
    LD A,B
    CP C
    RET NZ
    LD A,L
    CP E
    RET
; HL first child; select exact quantized PUCT; ties by prior then order.
s_select:
    IF S_V2_REPETITION
    ; Cached parent identity: high flag nibble is legal EP file+1 (zero=none).
    ; Restore before make_move saves parent metadata in the next undo record.
    LD A,(IY+13)
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    DEC A
    LD B,A
    INC A
    LD A,255
    JR Z,s_select_epready
    LD A,(s_api+5)
    NEG
    AND 0x70
    XOR 0x50
    OR B
s_select_epready:
    LD (s_api+35),A
    ENDIF
    IF S_V2_FPU_ENABLE
    PUSH HL
    LD L,(IY+12)
    LD A,L
    ADD A,A
    SBC A,A
    LD H,A
    LD DE,S_V2_FPU_REDUCTION
    OR A
    SBC HL,DE
    LD DE,-127
    CALL s_compare
    JR NC,s_fpuready
    EX DE,HL
s_fpuready:
    LD (s_fpu),HL
    POP HL
    ENDIF
    LD (s_iter),HL
    LD HL,0
    LD (s_score),HL
    XOR A
    LD (s_bprior),A
    ; floor sqrt(max(1,parent_visits)), bounded to32 for <=1024 visits.
    LD L,(IY+7)
    LD H,(IY+8)
    LD A,L
    OR H
    JR NZ,s_sqrtnonzero
    INC HL
s_sqrtnonzero:
    LD DE,1
    LD B,0
s_sqrtloop:
    OR A
    SBC HL,DE
    JR C,s_sqrtdone
    INC B
    INC DE
    INC DE
    JR s_sqrtloop
s_sqrtdone:
    LD A,B
    LD (s_sqrt),A
s_selectloop:
    LD HL,(s_iter)
    CALL s_node
    LD L,(IY+9)
    LD H,(IY+10)
    LD E,(IY+7)
    LD D,(IY+8)
    LD A,D
    OR E
    JR NZ,s_qvisited
    IF S_V2_FPU_ENABLE
    LD HL,(s_fpu)
    ELSE
    LD HL,0
    ENDIF
    JR s_qdone
s_qvisited:
    ; With <=255 visits every legal sum fits signed16. This also keeps
    ; the original direct-selection ABI and its fast arithmetic intact.
    LD A,D
    OR A
    JR NZ,s_qwide
    BIT 7,H
    PUSH AF
    CALL NZ,n_neg
    CALL s_div
    JR s_qrestore
s_qwide:
    LD A,(IY+14)
    BIT 7,A
    PUSH AF
    JR Z,s_qmagnitude
    ; Negate the complete signed24 value, propagating both borrows.
    XOR A
    SUB L
    LD L,A
    LD A,0
    SBC A,H
    LD H,A
    LD A,0
    SBC A,(IY+14)
s_qmagnitude:
    CALL s_div24
s_qrestore:
    POP AF
    ; Select uses opponent mean: positive child sum becomes negative Q.
    CALL Z,n_neg
s_qdone:
    LD (s_tmp),HL
    LD A,(s_sqrt)
    LD B,A
    LD E,(IY+11)
    LD D,0
    LD HL,0
s_priorproduct:
    ADD HL,DE
    DJNZ s_priorproduct
    IF S_V2_PUCT_QUARTERS != 4
    EX DE,HL
    LD HL,0
    LD B,S_V2_PUCT_QUARTERS
s_coeffproduct:
    ADD HL,DE
    DJNZ s_coeffproduct
    SRL H
    RR L
    SRL H
    RR L
    ENDIF
    LD E,(IY+7)
    LD D,(IY+8)
    INC DE
    CALL s_div
    LD DE,(s_tmp)
    ADD HL,DE
    ; Exact same PUCT ordering with a +128 unsigned score bias.
    LD DE,128
    ADD HL,DE
    LD DE,(s_score)
    PUSH HL
    OR A
    SBC HL,DE
    POP HL
    JR C,s_selectnext
    JR NZ,s_selecttake
    LD A,(s_bprior)
    CP (IY+11)
    JR NC,s_selectnext
s_selecttake:
    LD (s_score),HL
    LD A,(IY+11)
    LD (s_bprior),A
    LD HL,(s_iter)
    LD (s_best),HL
s_selectnext:
    LD L,(IY+5)
    LD H,(IY+6)
    LD (s_iter),HL
    LD A,H
    CP 255
    JP NZ,s_selectloop
    RET
; Read move logit at s_mp. Square 0x88 => square64. Return signed HL.
s_logit:
    LD HL,(s_mp)
    LD A,(HL)
    CALL s_square
    LD E,A
    LD D,0
    LD HL,s_out
    ADD HL,DE
    CALL s_signed
    PUSH HL
    LD HL,(s_mp)
    INC HL
    LD A,(HL)
    CALL s_square
    ADD A,64
    LD E,A
    LD D,0
    LD HL,s_out
    ADD HL,DE
    CALL s_signed
    POP DE
    ADD HL,DE
    PUSH HL
    LD HL,(s_mp)
    INC HL
    INC HL
    LD A,(HL)
    OR A
    JR Z,s_nopromologit
    ADD A,126
    LD E,A
    LD D,0
    LD HL,s_out
    ADD HL,DE
    CALL s_signed
    POP DE
    ADD HL,DE
    RET
s_nopromologit:
    POP HL
    RET
s_square: EQU history_sq64
s_signed:
    LD A,(HL)
    LD L,A
    ADD A,A
    SBC A,A
    LD H,A
    RET
; Atomic allocation: capacity tested before parent link or child writes.
s_expand:
    LD HL,(s_api+12)
    LD (s_count),HL
    LD A,H
    OR L
    RET Z
    LD DE,(s_api+30)
    ADD HL,DE
    LD BC,257
    OR A
    SBC HL,BC
    JR C,s_capacityok
    SET 2,(IY+13)
    LD A,(s_api+17)
    OR 4
    LD (s_api+17),A
    RET
s_capacityok:
    LD HL,(s_api+30)
    LD (s_start),HL
    LD (s_iter),HL
    LD (IY+3),L
    LD (IY+4),H
    SET 0,(IY+13)
    IF S_V2_REPETITION
    ; Cache only canonical LEGAL EP, not the raw double-pawn target.
    LD A,(s_api+35)
    INC A
    JR Z,s_expand_epready
    DEC A
    AND 7
    INC A
    RLCA
    RLCA
    RLCA
    RLCA
s_expand_epready:
    OR (IY+13)
    LD (IY+13),A
    ENDIF
    LD DE,(s_count)
    ADD HL,DE
    LD (s_api+30),HL
    LD HL,(s_count)
    LD (s_left),HL
    LD HL,s_moves
    LD (s_mp),HL
    LD HL,0x8000
    LD (s_max),HL
s_allocloop:
    CALL s_logit
    LD (s_tmp),HL
    LD DE,(s_max)
    PUSH HL
    CALL s_compare
    POP HL
    JR C,s_notmax
    LD (s_max),HL
s_notmax:
    LD HL,(s_iter)
    CALL s_node
    LD HL,(s_mp)
    LD A,(HL)
    LD (IY+0),A
    INC HL
    LD A,(HL)
    LD (IY+1),A
    INC HL
    LD A,(HL)
    LD (IY+2),A
    INC HL
    LD (s_mp),HL
    LD (IY+3),255
    LD (IY+4),255
    LD HL,(s_tmp)
    LD (IY+9),L
    LD (IY+10),H
    LD HL,(s_iter)
    INC HL
    LD (s_iter),HL
    LD (IY+5),L
    LD (IY+6),H
    LD HL,(s_left)
    DEC HL
    LD (s_left),HL
    LD A,H
    OR L
    JR NZ,s_allocloop
    LD (IY+5),255
    LD (IY+6),255
    LD HL,0
    LD (s_sum),HL
    LD HL,(s_start)
    LD (s_iter),HL
    LD HL,(s_count)
    LD (s_left),HL
s_weightloop:
    LD HL,(s_iter)
    CALL s_node
    LD E,(IY+9)
    LD D,(IY+10)
    LD HL,(s_max)
    OR A
    SBC HL,DE
    LD A,H
    OR A
    LD A,L
    JR Z,s_deltaready
    LD A,255
s_deltaready:
    LD E,A
    LD D,0
    LD HL,MODEL+1602
    ADD HL,DE
    LD E,(HL)
    LD D,0
    LD (IY+11),E
    LD HL,(s_sum)
    ADD HL,DE
    LD (s_sum),HL
    CALL s_expandnext
    JR NZ,s_weightloop
    LD HL,(s_start)
    LD (s_iter),HL
    LD HL,(s_count)
    LD (s_left),HL
s_normalizeloop:
    LD HL,(s_iter)
    CALL s_node
    ; weight * 255 = (weight << 8) - weight.
    LD H,(IY+11)
    LD L,0
    LD E,H
    LD D,0
    OR A
    SBC HL,DE
    LD DE,(s_sum)
    CALL s_div
    LD A,L
    OR A
    JR NZ,s_priorready
    INC A
s_priorready:
    LD (IY+11),A
    XOR A
    LD (IY+9),A
    LD (IY+10),A
    CALL s_expandnext
    JR NZ,s_normalizeloop
    RET
s_expandnext:
    LD HL,(s_iter)
    INC HL
    LD (s_iter),HL
    LD HL,(s_left)
    DEC HL
    LD (s_left),HL
    LD A,H
    OR L
    RET
    IF S_V2_SOLVER
; Separate theorem byte15: 0 UNKNOWN,1 WIN,2 LOSS (node side).
; Only a complete atomic child list permits the universal LOSS rule.
s_solve:
    LD A,(IY+15)
    OR A
    RET NZ
    BIT 0,(IY+13)
    RET Z
    LD L,(IY+3)
    LD H,(IY+4)
    LD A,H
    CP 255
    RET Z
    PUSH IY
    LD B,2
s_solveloop:
    CALL s_node
    LD A,(IY+15)
    CP 2
    JR Z,s_solvewin
    DEC A
    JR Z,s_solveall
    LD B,0
s_solveall:
    LD L,(IY+5)
    LD H,(IY+6)
    LD A,H
    CP 255
    JR NZ,s_solveloop
    JR s_solvedone
s_solvewin:
    LD B,1
s_solvedone:
    POP IY
    LD A,B
    OR A
    RET Z
    LD (IY+15),A
    DEC A
    LD A,127
    JR Z,s_solvevalue
    NEG
s_solvevalue:
    LD (IY+12),A
    RET
    ENDIF
s_bestroot:
    LD HL,(0x7003)
    LD A,H
    CP 255
    RET Z
    LD (s_iter),HL
    LD HL,0
    LD (s_score),HL
    XOR A
    LD (s_bprior),A
    IF S_V2_SOLVER
    LD (s_rank),A
    ENDIF
s_rootloop:
    LD HL,(s_iter)
    CALL s_node
    IF S_V2_SOLVER
    LD A,(IY+15)
    CP 1
    JR NZ,s_rootnotloss
    XOR A
    JR s_rootrank
s_rootnotloss:
    OR A
    JR NZ,s_rootrank
    INC A
s_rootrank:
    LD C,A
    LD A,(s_rank)
    CP C
    JR C,s_roottake
    JR NZ,s_rootnext
    ENDIF
    LD L,(IY+7)
    LD H,(IY+8)
    LD DE,(s_score)
    OR A
    SBC HL,DE
    JR C,s_rootnext
    JR NZ,s_roottake
    LD A,(s_bprior)
    CP (IY+11)
    JR NC,s_rootnext
s_roottake:
    IF S_V2_SOLVER
    LD A,C
    LD (s_rank),A
    ENDIF
    LD L,(IY+7)
    LD H,(IY+8)
    LD (s_score),HL
    LD A,(IY+11)
    LD (s_bprior),A
    PUSH IY
    POP HL
    LD DE,s_api+18
    LD BC,3
    LDIR
s_rootnext:
    LD L,(IY+5)
    LD H,(IY+6)
    LD (s_iter),HL
    LD A,H
    CP 255
    JR NZ,s_rootloop
    RET
search_end:
