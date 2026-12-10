; Full legal normalization; incremental NN-ranked admission, never fixed TopK.
w_target: EQU 0x6DBC
w_count: EQU 0x6DBE
w_revisit:
    BIT 2,(IY+13)
    RET Z
    LD A,(s_api+31)
    OR A
    RET NZ
    LD A,(IY+7)
    AND 3
    RET NZ
    CALL root_gen
    CALL nn_evaluate_search
s_expand:
    CALL s_current
    BIT 0,(IY+13)
    JR NZ,w_haslist
    LD (IY+3),255
    LD (IY+4),255
w_haslist:
    LD L,(IY+3)
    LD H,(IY+4)
    LD BC,0
w_countloop:
    LD A,H
    CP 255
    JR Z,w_counted
    CALL s_node
    INC BC
    LD L,(IY+5)
    LD H,(IY+6)
    JR w_countloop
w_counted:
    LD (w_count),BC
    CALL s_current
    LD HL,(s_api+12)
    LD A,(s_depth)
    OR A
    JR Z,w_targetready
    LD A,(s_api+11)
    OR A
    JR NZ,w_targetready ; root and checked nodes eagerly admit all when space exists
    LD L,(IY+7)
    LD H,(IY+8)
    SRL H
    RR L
    SRL H
    RR L
    INC HL
    INC HL ; K(N)=min(L,2+floor(N/4)), bounded by legal-count below
w_targetready:
    LD (w_target),HL
    LD HL,0x8000
    LD (s_max),HL
    CALL w_scaninit
w_maxloop:
    CALL s_logit
    LD DE,(s_max)
    CALL s_compare
    JR C,w_maxnext
    LD (s_max),HL
w_maxnext:
    CALL w_scannext
    JR NZ,w_maxloop
    LD HL,0
    LD (s_sum),HL
    CALL w_scaninit
w_sumloop:
    CALL s_logit
    CALL w_weight
    LD HL,(s_sum)
    ADD HL,DE
    LD (s_sum),HL
    CALL w_scannext
    JR NZ,w_sumloop
w_admit:
    CALL s_current
    LD HL,(w_count)
    LD DE,(s_api+12)
    OR A
    SBC HL,DE
    JR C,w_partial
    RES 2,(IY+13)
    RET
w_partial:
    SET 2,(IY+13)
    LD HL,(w_count)
    LD DE,(w_target)
    OR A
    SBC HL,DE
    RET NC
    LD HL,(s_api+30)
    LD A,H
    OR A
    JR Z,w_room
    LD A,(s_api+17)
    OR 4
    LD (s_api+17),A
    RET
w_room:
    LD HL,0x8000
    LD (s_score),HL
    CALL w_scaninit
w_find:
    CALL s_current
    LD L,(IY+3)
    LD H,(IY+4)
 w_existing:
    LD A,H
    CP 255
    JR Z,w_missing
    CALL s_node
    LD HL,(s_mp)
    LD A,(HL)
    CP (IY+0)
    JR NZ,w_link
    INC HL
    LD A,(HL)
    CP (IY+1)
    JR NZ,w_link
    INC HL
    LD A,(HL)
    CP (IY+2)
    JR Z,w_findnext
w_link:
    LD L,(IY+5)
    LD H,(IY+6)
    JR w_existing
w_missing:
    CALL s_logit
    LD DE,(s_score)
    CALL s_compare
    JR C,w_findnext
    JR Z,w_findnext
    LD (s_score),HL
    LD HL,(s_mp)
    LD (s_best),HL
w_findnext:
    CALL w_scannext
    JR NZ,w_find
    CALL s_current
    LD L,(IY+3)
    LD H,(IY+4)
    LD (s_start),HL
    SET 0,(IY+13)
    LD A,(s_api+35)
    INC A
    JR Z,w_epready
    DEC A
    AND 7
    INC A
    RLCA
    RLCA
    RLCA
    RLCA
w_epready:
    OR (IY+13)
    LD (IY+13),A
    LD HL,(s_api+30)
    LD (IY+3),L
    LD (IY+4),H
    PUSH HL
    INC HL
    LD (s_api+30),HL
    POP HL
    CALL s_node
    LD HL,(s_best)
    LD A,(HL)
    LD (IY+0),A
    INC HL
    LD A,(HL)
    LD (IY+1),A
    INC HL
    LD A,(HL)
    LD (IY+2),A
    LD (IY+3),255
    LD (IY+4),255
    LD HL,(s_start)
    LD (IY+5),L
    LD (IY+6),H
    LD HL,(s_score)
    CALL w_weight
    LD H,E
    LD L,0
    OR A
    SBC HL,DE
    LD DE,(s_sum)
    CALL s_div
    LD A,L
    OR A
    JR NZ,w_prior
    INC A
w_prior:
    LD (IY+11),A
    LD HL,(w_count)
    INC HL
    LD (w_count),HL
    JP w_admit
w_weight:
    EX DE,HL
    LD HL,(s_max)
    OR A
    SBC HL,DE
    LD A,H
    OR A
    LD A,L
    JR Z,w_delta
    LD A,255
w_delta:
    LD DE,1 ; lossless implicit suffix: all differences >=83 have weight1
    CP 83
    RET NC
    LD E,A
    LD D,0
    LD HL,MODEL+1698
    ADD HL,DE
    LD E,(HL)
    RET
w_scaninit:
    LD HL,s_moves
    LD (s_mp),HL
    LD HL,(s_api+12)
    LD (s_left),HL
    RET
w_scannext:
    LD HL,(s_mp)
    INC HL
    INC HL
    INC HL
    LD (s_mp),HL
    LD HL,(s_left)
    DEC HL
    LD (s_left),HL
    LD A,H
    OR L
    RET
