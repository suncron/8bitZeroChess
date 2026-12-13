; Exact ZPV1 sparse integer inference. No ROM calls; MODEL supplied by parent.
; All private mutable state is in NN_SCRATCH/SEARCH_SCRATCH, never code.
s_api: EQU 0x6d00
s_board: EQU 0x6d80
s_moves: EQU 0x6e00
s_out: EQU 0x7100
s_hidden: EQU 0x7185
n_acc: EQU 0x73e0
n_sq: EQU 0x73e8
n_output_mode: EQU 0x73eb ; 0=full, 1=Value only, 2=Value and lazy policy
n_hp: EQU 0x73ec
; Board-only cache is kept current by make/unmake write barriers.
; n_cache's former packed-snapshot allocation holds the feature target pointer.
; n_raw remains four UNCLIPPED signed16 accumulators. Metadata is never cached.
n_cache: EQU s_api+72
n_raw: EQU s_api+104
n_valid: EQU s_api+112
n_mode: EQU s_api+113
n_bias: EQU 0x73ee ; output-phase alias after input-delta scratch is dead
n_remove: EQU 0x73ee
n_new: EQU 0x73ef
nn_evaluate_value:
    LD A,1
    JR n_begin
video_tree_iy:
nn_evaluate:
    XOR A
    LD (n_valid),A
    JR n_begin
nn_evaluate_search:
    LD A,2
; Sixteen direction outputs, in a separate span from the square heads.
n_mask: EQU 0x73f0
n_begin:
    LD (n_output_mode),A
    LD HL,n_acc
    LD (n_cache),HL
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
    JR NZ,n_error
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
    JR NZ,n_error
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
    JR NC,n_error
    INC HL
    DJNZ n_vb1
    LD BC,596
n_vw2:
    LD A,(HL)
    ADD A,31
    CP 63
    JR NC,n_error
    INC HL
    DEC BC
    LD A,B
    OR C
    JR NZ,n_vw2
    JR n_vb2_start
n_error:
    LD A,1
    LD (s_api+36),A
    JP dispatch_invalid ; status 5, no flag changes
n_vb2_start:
    LD B,149
n_vb2:
    LD E,(HL)
    INC HL
    LD A,(HL)
    INC HL
    ADD A,16
    CP 32 ; signed high byte -16..15 admits every low byte
    JR C,n_vb2_ok
    jr NZ,n_error
    LD A,E ; high +16 admits only +4096 exactly
    OR A
    jr NZ,n_error
n_vb2_ok:
    DJNZ n_vb2
    LD DE,n_lut
    LD BC,0x53FF ;83 exact expected bytes, first255
n_vlut:
    LD A,C
    CP (HL)
    JR NZ,n_error
    INC HL
    DEC B
    JR Z,n_vlut_done
    LD A,(DE)
    BIT 0,B
    JR Z,n_vlut_low
    RRCA
    RRCA
    RRCA
    RRCA
    INC DE
n_vlut_low:
    AND 15
    NEG
    ADD A,C
    LD C,A
    JR n_vlut
n_vlut_done:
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
    XOR A
    LD (n_remove),A
    LD (n_sq),A
n_boardloop:
    LD A,(n_sq)
    LD E,A
    AND 7
    NEG
    ADD A,E
    ADD A,E ; 2*square-file = rank*16+file
    OR 128
    LD E,A
    LD D,0x6d
    LD A,(DE)
    CALL n_piecefeature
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
n_cached:
    LD HL,n_raw
    LD DE,n_acc
    LD BC,8
    LDIR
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
    ; BC streams both output spans, IY streams the immutable W2 rows.
    ; Bias is the only persistent pointer spill; HL holds the signed dot.
n_output_select:
    LD A,(n_output_mode)
    OR A
    JR Z,n_output_setup
    DEC A
    JR Z,n_value_setup
    ; -128 is outside the clip range. Invalidate once per activation, after
    ; legal generation; only s_logit can populate these private cache entries.
    LD HL,s_out
    LD DE,s_out+1
    LD BC,131
    CALL n_invalidate
    LD HL,n_mask
    LD DE,n_mask+1
    LD C,15
    CALL n_invalidate
n_value_setup:
    ; Same dot, scaling and mirror; bypass both policy spans.
    LD BC,s_out+132
    LD IY,MODEL+804+4*132
    LD HL,MODEL+1400+2*132
    JR n_output_bias
n_output_setup:
    LD BC,s_out
    LD IY,MODEL+804
    LD HL,MODEL+1400
n_output_bias:
    LD (n_bias),HL
n_output:
    CALL n_dotstart
    LD (BC),A
    INC C
    JR Z,n_output_done ; F0..FF ends on byte wrap
    LD A,C
    CP 0x85 ; 00..84 inclusive, last byte is the value
    JR NZ,n_output
    LD A,(n_output_mode)
    OR A
    JR NZ,n_output_done
    LD BC,n_mask
    JR n_output
n_output_done:
    LD A,(s_out+132)
    LD (s_api+21),A
    RET
n_invalidate:
    LD (HL),128
    LDIR
    RET
n_dotstart:
    LD HL,(n_bias)
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    LD (n_bias),HL
    EX DE,HL
    PUSH BC
    LD BC,s_hidden
n_dot_feature:
    LD A,(BC)
    LD E,(IY+0)
    CALL n_mul
    INC IY
    INC C
    LD A,C
    CP (s_hidden+4) & 255
    JR NZ,n_dot_feature
    POP BC
    ; Quotient fits in a signed byte exactly when H is F8..07. Compose
    ; its nibbles directly, including floor for negative nonmultiples of 16.
    LD A,H
    ADD A,8
    CP 16
    JR NC,n_outoverflow
    LD A,H
    XOR L
    AND 15
    XOR L ; high nibble from L, low nibble from H; then swap
    RLCA
    RLCA
    RLCA
    RLCA
    CP 128
    RET NZ ; -128 uses the negative saturation below
n_outoverflow:
    LD A,H
    ADD A,A
    SBC A,A
    XOR 127
    OR 1 ; exact signed saturation, never emit -128
   RET
; HL is the physical slot. Resolve its row once and share the full dot kernel.
; Preserve all caller state needed by the move decoder; IX is ROM-owned.
n_policy_miss:
   PUSH DE
   PUSH IY
   PUSH HL
   LD A,L
   BIT 1,H
   JR Z,n_policy_row
   SUB 0xF0-133
n_policy_row:
   LD L,A
   LD H,0
   ADD HL,HL
   PUSH HL
   LD DE,MODEL+1400
   ADD HL,DE
   LD (n_bias),HL
   POP HL
   ADD HL,HL
   LD DE,MODEL+804
   ADD HL,DE
   PUSH HL
   POP IY
   CALL n_dotstart
   POP HL
   LD (HL),A
   POP IY
   POP DE
   RET
n_mul:
    ; HL += signed E times unsigned A. ADD HL,DE preserves Z from SRL.
    OR A
    RET Z
    LD D,0
    BIT 7,E
    JR Z,n_mulbit0
    DEC D
n_mulbit0:
    SRL A
    JR NC,n_mulnoadd0
    ADD HL,DE
n_mulnoadd0:
    RET Z
    SLA E
    ; w and 2*w,4*w all fit signed8 (|w| <=31); D stays sign-extension.
    SRL A
    JR NC,n_mulnoadd1
    ADD HL,DE
n_mulnoadd1:
    RET Z
    SLA E
n_mulbit:
    SRL A
    JR NC,n_mulnoadd
    ADD HL,DE
n_mulnoadd:
    RET Z
    SLA E
    RL D
    JR n_mulbit
n_mulend:
; All policy, promotion and value heads are exact in both entry modes.
n_square: EQU history_sq64
 ; Board write barrier. Legality probes temporarily invalidate tracking.
n_zero:
    PUSH AF
    XOR A
    CALL n_store
    POP AF
    RET
n_store:
    PUSH AF
    LD A,(n_valid)
    OR A
    JR Z,n_store_plain
    POP AF
    PUSH AF
    LD (n_new),A
    PUSH BC
    PUSH DE
    PUSH HL
    LD A,L
    CALL n_square
    LD (n_sq),A
    LD DE,n_raw
    LD (n_cache),DE
    LD A,1
    LD (n_remove),A
    LD A,(HL)
    CALL n_piecefeature
    XOR A
    LD (n_remove),A
    LD A,(n_new)
    CALL n_piecefeature
    POP HL
    POP DE
    POP BC
n_store_plain:
    POP AF
    LD (HL),A
    RET
; Apply a changed board piece, with signed removal before addition.
n_piecefeature:
    OR A
    RET Z
    DEC A
    BIT 3,A ; nonempty piece codes 1..6 (White) or 9..14 (Black)
    JR Z,n_white
    SUB 2
n_white:
    LD L,A
    LD H,0
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    LD A,(n_sq) ; 0..63, disjoint from the row offset
    OR L
    LD L,A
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
    LD HL,(n_cache)
    LD B,4
n_floop:
    LD E,(HL)
    INC HL
    LD D,(HL)
    ; Consume the original eight bits once. Any carry shifted in at the
    ; top cannot reach either tested bit in these four iterations.
    RR C
    JR NC,n_fminus
    INC DE
n_fminus:
    RR C
    JR NC,n_fwrite
    DEC DE
n_fwrite:
    LD (HL),D
    DEC HL
    LD (HL),E
    INC HL
    INC HL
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
    ; ZPV1 version3: output132 stays WHITE-relative; directions133..148.
    DEFB 90,80,86,49,3,4,16,3,149,0,0,4,31,0,0,0
n_lut:
    DEFB 255,206,204,170,154,136,119,102,86,85,84,67,52,51,50,34,35,33,18,18,33,17,17,16,17,16,1,1,1,1,16,0,1,0,1,0,16,0,0,0,0
search_nn_end:

    INCLUDE "search_v2_params.inc"
; Bounded PUCT. Nodes are allocated contiguously, links contain indices.
s_fpu: EQU s_api+39
s_rank: EQU s_api+41
s_path: EQU 0x71c0
s_depth: EQU 0x71e0
w_slot: EQU 0x71e1 ; admission index, no longer a request copy
s_cur: EQU 0x71e2
s_best: EQU 0x71e4
s_score: EQU 0x71e6
s_iter: EQU 0x71e8
s_value: EQU 0x71ea
s_bprior: EQU 0x71eb
s_roottrip: EQU 0x71ec
s_sqrt: EQU 0x71ef
s_left: EQU 0x71f0
s_max: EQU 0x71f2
s_sum: EQU 0x71f4
s_start: EQU 0x71f6
s_mp: EQU 0x71f8
s_count: EQU 0x71fa
s_top: EQU 0x71fc
s_tmp: EQU 0x71fd
s_error: EQU 0x71ff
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
    LD A,(t_mode)
    DEC A
    JR NZ,s_fixed_limit
    LD HL,65535
s_fixed_limit:
    LD (s_api+126),HL
    ; Old dead low-byte request copy removed; API+126 is authoritative.
    IF S_V2_REPETITION
    ; HWORK is often exactly the playable board packed into 64 bytes.
    ; Borrow the proven-restored board as its rewind source only on equality;
    ; the generic native-entry ABI still saves/restores arbitrary HWORK bytes.
    CALL history_compare
    JR Z,s_historymark
    LD HL,HWORK
    LD B,32
s_historysave:
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    PUSH DE
    DJNZ s_historysave ; load/inc/push/DJNZ have preserved the comparison flags
s_historymark:
    PUSH AF
    ENDIF
    XOR A
    LD (s_error),A
    LD (t_reason),A
    LD (s_api+17),A
    LD (s_api+32),A
    LD HL,0
    LD (s_api+22),HL
    LD (s_api+24),HL
    LD (s_api+26),HL
    LD (t_base),HL
    LD (t_elapsed),HL
    LD (q_nodes),HL
    LD (q_cuts),HL
    LD (q_incomplete),A
    DEC HL ; initial clears above left HL=0
    LD (s_api+18),HL
    LD (s_api+20),A
    CALL tree_prepare
    CALL g_begin
s_sim:
    CALL r_capacity
    XOR A
    LD (s_depth),A
    LD HL,0
    LD (s_cur),HL
    LD (s_path),A
s_walk:
    CALL s_current
    IF S_V2_SOLVER
    CALL p_proof
    OR A
    JR NZ,s_cached
    ENDIF
    BIT 7,(IY+0)
    JR NZ,s_cached
    BIT 3,(IY+0)
    JR Z,s_leaf
    CALL w_revisit
    CALL s_current
    LD A,(s_api+48)
    CP 15
    JR NC,s_leaf
    LD L,(IY+3)
    LD H,0
    LD A,L
    OR A
    JR Z,s_leaf
    CALL s_select
    LD HL,(s_best)
    LD (s_cur),HL
    CALL s_node
    LD DE,s_api+2
    CALL p_move
    CALL make_move
    LD HL,s_depth
    INC (HL)
    LD C,(HL)
    LD A,(s_api+32)
    CP C
    JR NC,s_depthok
    LD A,C
    LD (s_api+32),A
s_depthok:
    LD A,C
    CALL s_path_at
    LD A,(s_cur)
    LD (HL),A
    jr s_walk
s_cached:
    LD A,(IY+11)
    JP s_backstart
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
    DEC A ; status here is nonzero
    LD A,0
    JR NZ,s_terminal
    LD A,129
s_terminal:
    LD (s_value),A
    CALL s_current
    SET 3,(IY+0)
    SET 7,(IY+0)
    LD (IY+11),A
    IF S_V2_SOLVER
    CP 129
    JR NZ,s_terminalunproven
    SET 7,(IY+2)
s_terminalunproven:
    ENDIF
    JR s_backup
s_neural:
    CALL rp_check
    JR C,s_backstart
    ; The depth-limited leaf goes straight to q_start, with no policy reader.
    LD A,(s_api+48)
    CP 15
    JR C,s_neural_policy
    CALL nn_evaluate_value
    JR s_neural_checked
s_neural_policy:
    CALL nn_evaluate_search
s_neural_checked:
    LD A,(s_api+1)
    CP 5
    JP Z,s_abort
    ; Public NN output/API21 stays raw WHITE. Convert once at consumption.
    CALL s_side_value
s_white_consumed:
    LD (s_value),A
    CALL s_current ; node-address arithmetic preserves A
    LD (IY+11),A
    LD A,(s_api+48)
    CP 15
    JR C,s_expandnow
    SET 7,(IY+1)
    LD HL,s_api+17
    SET 3,(HL) ; q_start overwrites A/HL
    JP q_start
s_expandnow:
    CALL s_expand
    CALL s_current
    BIT 3,(IY+0)
    JP Z,q_start
    JR s_backup
s_backstart:
    LD (s_value),A
s_backup:
    ; Recover each index from SEARCH_PATH, not from clobbered core registers.
    LD A,(s_depth)
    CALL s_path_at
    LD L,(HL)
    CALL s_node_l
    IF S_V2_SOLVER
    CALL s_solve
    CALL p_proof
    OR A
    JR Z,s_backunproven
    LD A,(IY+11)
    LD (s_value),A
s_backunproven:
    ENDIF
    INC (IY+5)
    JR NZ,s_visitincremented
    INC (IY+6)
s_visitincremented:
    LD A,(s_value)
    LD E,A
    ADD A,A
    SBC A,A
    LD D,A
    LD L,(IY+7)
    LD H,(IY+8)
    ADD HL,DE
    LD (IY+7),L
    LD (IY+8),H
    LD A,(IY+9)
    ADC A,D
    LD (IY+9),A
    LD A,(s_depth)
    OR A
    JR Z,s_simdone
    CALL unmake_move
    LD A,(s_value)
    NEG
    LD (s_value),A
    LD HL,s_depth
    DEC (HL)
    JR s_backup
s_simdone:
    LD HL,(s_api+26)
    INC HL
    LD (s_api+26),HL
    CALL ponder_poll
    JR Z,s_finish
    CALL timer_poll
    JP NZ,s_sim
    JR s_finish
s_abort:
    CALL tree_invalidate
    LD A,1
    LD (s_error),A
s_unwind:
    LD A,(s_depth)
    OR A
    JR Z,s_finish
    CALL unmake_move
    LD HL,s_depth
    DEC (HL)
    JR s_unwind
s_finish:
    LD HL,(TREE+5)
    LD (s_api+22),HL
    CALL g_final
    CALL root_gen
    XOR A
    LD (s_api+42),A
    LD (t_mode),A
    LD HL,s_roottrip
    LD DE,s_api+2
    LD BC,3
    LDIR
    IF S_V2_REPETITION
    POP AF
    JR NZ,s_historyrestore_start
    CALL history_work_from_board
    JR s_historydone
s_historyrestore_start:
    LD HL,HWORK+63
    LD B,32
s_historyrestore:
    POP DE
    LD (HL),D
    DEC HL
    LD (HL),E
    DEC HL
    DJNZ s_historyrestore
s_historydone:
    ENDIF
    LD A,(s_error)
    OR A
    RET Z
    JP dispatch_invalid ; internal error returns status 5
s_path_at:
    OR 0xc0 ; depths 0..15, one unsigned node index per ply
    LD L,A
    LD H,0x71
    RET
    INCLUDE "reuse.asm"
s_current:
    LD HL,(s_cur)
    JR s_node
s_node_a:
    LD L,A
s_node_l:
    LD H,0
s_node:
    LD D,H
    LD E,L
    ADD HL,HL
    ADD HL,DE
    ADD HL,HL
    ADD HL,HL
    LD DE,TREE
    ADD HL,DE
    PUSH HL
    POP IY
    RET
; Unsigned HL / DE => HL, truncating. All callers supply nonzero divisor.
s_div:
    XOR A
s_div24:
    LD BC,0
s_divloop:
    OR A
    SBC HL,DE
    SBC A,0
    JR C,s_divdone
    INC BC
    JR s_divloop
s_divdone:
    LD H,B
    LD L,C
    RET
; Signed comparison HL > DE, overflow-free; Z equal, C if HL<DE.
s_compare:
    LD A,D
    XOR 128
    LD B,A
    LD A,H
    XOR 128
    CP B ; BC is scratch at all signed-comparison call sites
    RET NZ
    LD A,L
    CP E
    RET
; HL first child; select exact quantized PUCT; ties by prior then order.
s_select:
    IF S_V2_REPETITION
    ; Cached parent identity: high flag nibble is legal EP file+1 (zero=none).
    ; Restore before make_move saves parent metadata in the next undo record.
    LD A,(IY+2)
    RRCA
    RRCA
    RRCA
    AND 15
    SUB 1 ; zero nibble underflows directly to no-EP sentinel $ff
    JR C,s_select_epready
    LD B,A
    LD A,(s_api+5)
    NEG
    AND 0x70
    XOR 0x50
    OR B
s_select_epready:
    LD (s_api+35),A
    ENDIF
    LD A,(s_depth)
    OR A
    JP Z,g_select
    IF S_V2_FPU_ENABLE
    PUSH HL
    LD L,(IY+11)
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
    LD L,(IY+5)
    LD H,(IY+6)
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
    CALL s_qvalue
s_qdone:
    LD (s_tmp),HL
    LD A,(s_sqrt)
    LD B,A
    LD E,(IY+10)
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
    LD E,(IY+5)
    LD D,(IY+6)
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
    CP (IY+10)
    JR NC,s_selectnext
s_selecttake:
    LD (s_score),HL
    LD A,(IY+10)
    LD (s_bprior),A
    LD HL,(s_iter)
    LD (s_best),HL
s_selectnext:
    LD L,(IY+4)
    LD H,0
    LD (s_iter),HL
    LD A,L
    OR A
    JR NZ,s_selectloop
    RET
s_qvalue:
    LD E,(IY+5)
    LD D,(IY+6)
    LD A,D
    OR E
    IF S_V2_FPU_ENABLE
    LD HL,(s_fpu)
    ELSE
    LD HL,0
    ENDIF
    RET Z
s_qmean:
    LD L,(IY+7)
    LD H,(IY+8)
    ; Every visit width uses the same exact signed24 mean.
s_qwide:
    LD A,(IY+9)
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
    SBC A,(IY+9)
s_qmagnitude:
    CALL s_div24
s_qrestore:
    POP AF
    ; Select uses opponent mean: positive child sum becomes negative Q.
    RET NZ
    JP n_neg ; tail-call, no extra stack
; Read move logit at s_mp. Square 0x88 => square64. Return signed HL.
s_logit:
    CALL s_direction
    ADD A,0xF0
    LD L,A
    LD H,0x73
    CALL s_policy_at
    PUSH IY
    LD IY,(s_mp)
    LD DE,2 ; D=head offset0/64, E=two ordinary square heads
s_square_heads:
    PUSH HL
    LD A,(IY+0)
    INC IY
    CALL s_square
    OR D
    CALL s_head
    POP BC
    ADD HL,BC
    LD A,D
    XOR 64
    LD D,A
    DEC E
    JR NZ,s_square_heads
    LD A,(IY+0)
    OR A
    JR Z,s_logits_done
    ADD A,126
    PUSH HL
    CALL s_head
    POP DE
    ADD HL,DE
s_logits_done:
    POP IY
    RET
; Absolute direction of a LEGAL 0x88 move; A=0..15.
; Legal rays have magnitude <=119, so signed-byte absolute value is exact.
; Rejecting/classifying invalid triples is not this internal entry's contract.
; Vertical/horizontal rays are direct; four knight exceptions use CPIR.
; Remaining legal diagonals are distinguished by magnitude bit3.
; Preserve BC/DE/HL and IX/IY; four immutable bytes and no new RAM.
s_direction:
    PUSH BC
    PUSH DE
    PUSH HL
    LD HL,(s_mp)
    LD E,(HL)
    INC HL
    LD A,(HL)
    SUB E
    LD E,A ; SUB already supplies sign for every legal delta
    JP P,s_dirpositive
    NEG
s_dirpositive:
    LD D,A
    AND 15
    JR Z,s_dirsign
    LD A,D
    CP 8
    LD A,2
    JR C,s_dirsign
s_dirknights:
    LD A,D
    LD BC,4
    LD HL,core_knights ; first four entries are the positive knight deltas
    CPIR
    JR NZ,s_dirdiagonal
    LD A,11
    SUB C
    JR s_dirsign
s_dirdiagonal:
    LD A,D
    RRCA
    RRCA
    RRCA
    AND 1
    ADD A,4
s_dirsign:
    BIT 7,E
    JR Z,s_dirdone
    LD D,1
    CP 4
    JR C,s_dirinvert
    LD D,3
    CP 8
    JR C,s_dirinvert
    LD D,7
s_dirinvert:
    XOR D
s_dirdone:
    POP HL
    POP DE
    POP BC
    RET
s_square: EQU history_sq64
    INCLUDE "widening.asm"

    IF S_V2_SOLVER
; Separate theorem byte15: 0 UNKNOWN,1 WIN,2 LOSS (node side).
; Only a complete atomic child list permits the universal LOSS rule.
s_solve:
    CALL p_proof
    OR A
    RET NZ
    BIT 3,(IY+0)
    RET Z
    LD L,(IY+3)
    LD A,L
    OR A
    RET Z
    PUSH IY
    LD B,2
    BIT 3,(IY+1)
    JR Z,s_solveloop
    LD B,0 ; incomplete child lists cannot establish universal LOSS
s_solveloop:
    CALL s_node_l
    CALL p_proof
    CP 2
    JR Z,s_solvewin
    DEC A
    JR Z,s_solveall
    LD B,0
s_solveall:
    LD L,(IY+4)
    LD A,L
    OR A
    JR NZ,s_solveloop
    JR s_solvedone
s_solvewin:
    LD B,1
s_solvedone:
    POP IY
    LD A,B
    OR A
    RET Z
    SET 7,(IY+2)
    DEC A
    LD A,127
    JR Z,s_solvevalue
    NEG
s_solvevalue:
    LD (IY+11),A
    RET
    ENDIF
s_bestroot:
    ; Internal entry: A exact nonzero root proof, root has a child.
    DEC A
    LD A,(TREE+3)
    LD L,A
    JR NZ,s_root_proof_take
s_root_proof_loop:
    CALL s_node_l
    CALL p_proof
    CP 2
    JR Z,s_root_proof_move
    LD L,(IY+4)
    JR s_root_proof_loop
s_root_proof_take:
    CALL s_node_l
s_root_proof_move:
    LD DE,s_api+18
    JP p_move
search_end:

; Fixed-page policy lookup. A full public forward has no sentinel entries.
s_head:
    LD L,A
    LD H,0x71
s_policy_at:
    LD A,(HL)
    CP 128
    CALL Z,n_policy_miss
s_signed:
    LD A,(HL)
    LD L,A
    ADD A,A
    SBC A,A
    LD H,A
    RET
s_side_value:
    LD A,(s_api+5)
    OR A
    LD A,(s_api+21)
    RET Z
    NEG
    RET
    INCLUDE "continuation.asm"
; Packed node access contract. IY points to 12-byte node.
; All move consumers MUST mask sideband bits before rules/commit.
; DE destination, returns DE+2, A clobbered, BC/HL/IY preserved.
p_move:
    LD A,(IY+0)
    AND 0x77
    LD (DE),A
    INC DE
    LD A,(IY+1)
    AND 0x77
    LD (DE),A
    INC DE
    LD A,(IY+2)
    AND 7
    LD (DE),A
    RET
; Match exact decoded coordinates and promotion. E=from, D=to, B=promotion.
; All flags/proofs embedded in the node are ignored. Z iff equal.
p_match:
    LD A,(IY+0)
    AND 0x77
    CP E
    RET NZ
    LD A,(IY+1)
    AND 0x77
    CP D
    RET NZ
    LD A,(IY+2)
    AND 7
    CP B
    RET
; Exact proof enum; value extremum alone NEVER establishes proof.
; A/F clobbered, all other registers preserved.
p_proof:
    XOR A
    BIT 7,(IY+2)
    RET Z
    LD A,(IY+11)
    CP 127
    LD A,1
    RET Z
    INC A
    RET
