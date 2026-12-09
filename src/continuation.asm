; Iterative bounded tactical DFS, NEVER recursive on the ROM stack.
; 16 absolute-ply frames x3 bytes in previously unused CORE_SCRATCH 6D89..6DB8.
; Frame: next full-legal-list index u16, best signed8 STM estimate.
; Root/child legal lists regenerated after unmake; no child NN policy reuse.
q_frames: EQU 0x6D89
q_base: EQU 0x6DB9
q_left: EQU 0x6DBA
q_result: EQU 0x6DBB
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
    LD A,(s_api+48)
    LD B,A
    LD A,(s_top)
    LD C,A
    LD A,B
    SUB C
    LD B,A
    LD A,(s_api+32)
    CP B
    JR NC,q_depth_ready
    LD A,B
    LD (s_api+32),A
q_depth_ready:
    CALL root_gen
    LD A,(s_api+1)
    CP 5
    JP Z,s_abort ; valid positions cannot overflow full legal buffer
    OR A
    JR Z,q_claim
    CP 1
    LD A,0
    JP NZ,q_return
    LD A,129
    JP q_return
q_claim:
    LD A,(s_api+33)
    OR A
    LD A,0
    JP NZ,q_return
    CALL nn_evaluate_search
    LD A,(s_api+5)
    OR A
    LD A,(s_api+21)
    JR Z,q_white
    NEG
q_white:
    LD (q_result),A
    LD A,(s_api+48)
    CP 15 ; slot15 must remain available for legality probe make/unmake
    JP NC,q_limit
    LD A,(q_left)
    OR A
    JP Z,q_limit
    CALL q_frame
    LD (IY+0),0
    LD (IY+1),0
    LD A,(s_api+11)
    OR A
    LD A,(q_result)
    JR Z,q_seed
    LD A,129 ; checked: no stand pat, start below/equal all legal scores
q_seed:
    LD (IY+2),A
q_scan:
    CALL q_frame
    LD L,(IY+0)
    LD H,(IY+1)
    LD DE,(s_api+12)
    OR A
    SBC HL,DE
    JR NC,q_complete
    LD L,(IY+0)
    LD H,(IY+1)
    PUSH HL
    INC HL
    LD (IY+0),L
    LD (IY+1),H
    POP DE
    LD H,D
    LD L,E
    ADD HL,HL
    ADD HL,DE
    LD DE,s_moves
    ADD HL,DE
    LD DE,s_api+2
    LD BC,3
    LDIR
    LD A,(s_api+11)
    OR A
    JR NZ,q_tactical
    LD A,(s_api+4)
    OR A
    JR NZ,q_tactical ; every promotion, quiet and capture
    LD A,(s_api+3)
    OR 128
    LD L,A
    LD H,0x68
    LD A,(HL)
    OR A
    JR NZ,q_tactical
    ; Empty-target diagonal pawn move is legal EP (list already legal).
    LD A,(s_api+2)
    OR 128
    LD L,A
    LD A,(HL)
    AND 7
    DEC A
    JR NZ,q_scan
    LD A,(s_api+2)
    LD B,A
    LD A,(s_api+3)
    XOR B
    AND 7
    JR Z,q_scan
q_tactical:
    LD A,(q_left)
    OR A
    JR Z,q_partial
    DEC A
    LD (q_left),A
    CALL make_move
    JP q_enter
q_complete:
    LD A,(IY+2)
    jr q_return
q_partial:
    CALL q_markcut
    CALL q_frame
    LD A,(IY+2)
    jr q_return
q_limit:
    ; Depth/work exhausted in check returns raw NN, explicitly incomplete.
    CALL q_markcut
    LD A,(q_result)
q_return:
    LD (q_result),A
    LD A,(s_api+48)
    LD B,A
    LD A,(q_base)
    CP B
    JR Z,q_done
    CALL unmake_move
    CALL root_gen ; restore canonical EP/history and full parent move list
    CALL q_frame
    LD A,(q_result)
    NEG
    LD E,A
    ADD A,128
    LD B,A
    LD A,(IY+2)
    ADD A,128
    CP B
    JP NC,q_scan
    LD (IY+2),E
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
    LD A,(s_api+48)
    LD E,A
    LD D,0
    LD L,A
    LD H,D
    ADD HL,HL
    ADD HL,DE
    LD DE,q_frames
    ADD HL,DE
    PUSH HL
    POP IY
    RET
