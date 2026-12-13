; Iterative bounded tactical DFS, NEVER recursive on the ROM stack.
; Nine relative-ply slots x3 bytes at $7189..$71a3 (inclusive).
; q_left budgets eight total makes; base+8 cannot allocate another frame.
; $71a8..$71b7 is reserved for the core legality/EP probe at active 16.
; Cursor: next eligible legal index (u16), high=$ff when exhausted; best signed8.
; Look one eligible sibling ahead while the parent list is still available.
q_frames: EQU 0x7189
q_base: EQU 0x71b9
q_left: EQU 0x71ba
q_result: EQU 0x71bb
q_nodes: EQU s_api+120 ; unsigned16 entered tactical positions
q_cuts: EQU s_api+122 ; unsigned16 truncation events
q_incomplete: EQU s_api+124 ; any nonterminal resource cutoff (not proof)
q_start:
    LD A,(s_api+48)
    LD (q_base),A
    LD A,8 ; shared child work across ALL branches of this simulation
    LD (q_left),A
q_enter:
    LD HL,(q_nodes)
    INC HL
    LD (q_nodes),HL
    LD HL,s_top
    LD A,(s_api+48)
    SUB (HL)
    LD HL,s_api+32
    CP (HL)
    JR C,q_depth_ready
    LD (HL),A
q_depth_ready:
    CALL root_gen
    LD A,(s_api+1)
    CP 5
    JP Z,s_abort ; valid positions cannot overflow full legal buffer
    OR A
    JR Z,q_claim
    DEC A ; status already known nonzero
    LD A,0
    JR NZ,q_terminal
    LD A,129
q_terminal:
    JP q_return
q_claim:
    LD A,(s_api+33)
    OR A
    LD A,0
    JP NZ,q_return
    CALL nn_evaluate_value
    CALL s_side_value
q_white:
    LD (q_result),A
    LD A,(s_api+48)
    CP 16 ; no real make may consume the extra probe frame
    JP NC,q_limit
    LD A,(q_left)
    OR A
    JP Z,q_limit
    CALL q_frame
    XOR A
    LD (IY+0),A
    LD (IY+1),A
    LD A,(s_api+11)
    OR A
    LD A,(q_result)
    JR Z,q_seed
    LD A,129 ; checked: no stand pat, start below/equal all legal scores
q_seed:
    LD (IY+2),A
q_scan:
    CALL q_next
    JR NC,q_complete
q_tactical:
    LD A,(q_left)
    OR A
    JR Z,q_partial
    DEC A
    LD (q_left),A
    PUSH HL ; packed pointer; reload CF/CT/CP for the real make
    CALL q_advance
    JR C,q_prepared
    LD (IY+1),255
q_prepared:
    POP HL
    CALL m_load
    CALL make_move
    JP q_enter
q_advance:
    INC (IY+0)
    JR NZ,q_next
    INC (IY+1)
q_next:
    LD L,(IY+0)
    LD H,(IY+1)
    LD DE,(s_api+12)
    OR A
    SBC HL,DE
    RET NC
    ADD HL,DE
    ADD HL,HL
    LD DE,s_moves
    ADD HL,DE
    CALL m_load
    OR A
    JR NZ,q_found ; every promotion
    LD A,(s_api+11)
    OR A
    JR NZ,q_found ; every evasion
    LD C,D
    SET 7,C
    LD B,0x6d
    LD A,(BC)
    OR A
    JR NZ,q_found
    ; Empty-target diagonal pawn move is legal EP (list already legal).
    LD A,D
    XOR E
    AND 7
    JR Z,q_advance
    LD C,E
    SET 7,C
    LD A,(BC)
    AND 7
    DEC A
    JR NZ,q_advance
q_found:
    SCF
    RET
q_complete:
    LD A,(IY+2)
    jr q_return
q_partial:
    CALL q_markcut
    JR q_complete
q_limit:
    ; Depth/work exhausted in check returns raw NN, explicitly incomplete.
    CALL q_markcut
    LD A,(q_result)
q_return:
    LD (q_result),A
    LD HL,q_base
    LD A,(s_api+48)
    CP (HL) ; only Z used
    JR Z,q_done
    CALL unmake_move
    CALL q_frame
    LD A,(q_result)
    NEG
    LD E,A
    ADD A,128
    LD B,A
    LD A,(IY+2)
    ADD A,128
    CP B
    JR NC,q_updated
    LD (IY+2),E
q_updated:
    BIT 7,(IY+1)
    JR NZ,q_complete ; exhausted suffix, regardless of work budget
    LD A,(q_left)
    OR A
    JR Z,q_partial ; a known eligible sibling was not searched
    CALL root_gen ; fallback: live sibling, list overwritten by child
    CALL q_frame
    JP q_scan
q_done:
    LD A,(q_result)
    LD (s_value),A
    JP s_backup ; no q result ever enters the theorem byte
q_markcut:
    LD HL,(q_cuts)
    INC HL
    LD (q_cuts),HL
    LD A,1
    LD (q_incomplete),A
    RET
q_frame:
    LD HL,q_base
    LD A,(s_api+48)
    SUB (HL)
    LD L,A
    ADD A,A
    ADD A,L
    ADD A,q_frames & 255
    LD L,A
    LD H,0x71
    PUSH HL
    POP IY
    RET
; Exact existential WIN on a childless ply-one record: certificate is
; the executed legal mate reply, not retained as a second resident node.
; Expanded+partial protects this leaf from eviction even after stats reset
; and forces fresh initialization on a real move/reroot. Do not mark the
; board terminal, don't touch links, and don't infer anything from misses.
rp_check:
    LD A,(s_depth)
    DEC A
    JR NZ,rp_no
    LD A,(s_top)
    OR A
    JR NZ,rp_no
    CALL s_current
    LD A,(IY+5)
    OR (IY+6)
    JR NZ,rp_no
    BIT 3,(IY+0)
    JR NZ,rp_no
    LD A,4
    LD (q_left),A
    CALL w_scaninit
rp_scan:
    LD HL,(s_mp)
    CALL m_load
    CALL make_move
    LD A,(s_api+5)
    CALL core_king_check
    OR A
    JR Z,rp_noncheck
    CALL root_gen
rp_checked:
    LD A,(s_api+1)
    CP 1
    JR Z,rp_seed
    CALL unmake_move
    CALL root_gen
    LD HL,q_left
    DEC (HL)
    JR Z,rp_no
    JR rp_next
rp_noncheck:
    CALL unmake_move
rp_next:
    CALL w_scannext
    JR NZ,rp_scan
rp_no:
    OR A
    RET
rp_seed:
    CALL unmake_move
    CALL s_current
    SET 3,(IY+0)
    SET 3,(IY+1)
    SET 7,(IY+2)
    LD (IY+11),127
    LD HL,s_api+32
    LD A,(HL)
    CP 2
    JR NC,rp_hit
    LD (HL),2
rp_hit:
    LD A,127
    SCF
    RET

; Final selection only. Keep the tournament winner unless the opponent
; has exact WIN. Otherwise take the first resident without that theorem.
; All known losses: the last resident remains in IY, a legal move.
rp_final:
    CALL g_selected_node
    CALL p_proof
    DEC A
    RET NZ
    LD A,(TREE+3)
    LD L,A
rp_unsampled:
    CALL s_node_l
    CALL p_proof
    DEC A
    RET NZ
    LD L,(IY+4)
    LD A,L
    OR A
    JR NZ,rp_unsampled
    RET
