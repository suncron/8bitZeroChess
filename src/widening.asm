; Full legal normalization; incremental NN-ranked admission, never fixed TopK.
w_target: EQU 0x71bc
w_count: EQU 0x71be
w_revisit:
    BIT 3,(IY+1)
    RET Z
    LD A,(s_api+31)
    OR A
    RET NZ
    LD A,(IY+5)
    AND 3
    RET NZ
    CALL root_gen
    CALL nn_evaluate_search
s_expand:
    CALL s_current
    BIT 3,(IY+0)
    JR NZ,w_haslist
    LD (IY+3),0
w_haslist:
    LD L,(IY+3)
    LD BC,0
w_countloop:
    LD A,L
    OR A
    JR Z,w_counted
    CALL s_node_l
    INC BC
    LD L,(IY+4)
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
    LD L,(IY+5)
    LD H,(IY+6)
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
    CALL m_logit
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
    CALL m_logit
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
    RES 3,(IY+1)
    RET
w_partial:
    SET 3,(IY+1)
    LD HL,(w_count)
    LD DE,(w_target)
    OR A
    SBC HL,DE
    RET NC
    LD HL,(s_api+30)
    LD A,H
    OR A
    JR Z,w_allocate
    LD HL,s_api+17
    SET 2,(HL) ; capacity-full branch no longer needs the allocated count
    ; Only extend a childless interior frontier; never evict for widening.
    LD A,(s_depth)
    CP 3
    RET C
    LD A,(IY+3)
    OR A
    RET NZ
    CALL w_evict
    RET NC
    JR w_take_slot
w_allocate:
    LD A,L
    INC HL
    LD (s_api+30),HL
w_take_slot:
    LD (w_slot),A
w_room:
    LD HL,0x8000
    LD (s_score),HL
    CALL w_scaninit
w_find:
    CALL s_current
    LD L,(IY+3)
 w_existing:
    LD A,L
    OR A
    JR Z,w_missing
    CALL s_node_l
    LD HL,(s_mp)
    CALL m_decode
    CALL p_match
    JR Z,w_findnext
w_link:
    LD L,(IY+4)
    JR w_existing
w_missing:
    CALL m_logit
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
    LD H,0
    LD (s_start),HL
    SET 3,(IY+0)
    LD A,(s_api+35)
    INC A
    JR Z,w_epready
    DEC A
    AND 7
    INC A
    RLCA
    RLCA
    RLCA
w_epready:
    OR (IY+2)
    LD (IY+2),A
    LD A,(w_slot)
    LD (IY+3),A
    CALL s_node_a
    LD HL,(s_best)
    CALL m_decode
    LD (IY+0),E
    LD (IY+1),D
    LD (IY+2),B
    XOR A
    LD (IY+3),A
    LD (IY+11),A
    LD HL,(s_start)
    LD (IY+4),L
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
    LD (IY+10),A
    LD HL,(w_count)
    INC HL
    LD (w_count),HL
    JP w_admit
; Walk newer owners only. Any head child is strictly newer than its
; owner, hence cannot be an active node or violate topological reroot.
; The old owner is not proved and becomes partial. An unexpanded,
; zero-visit child has neither a proof nor outstanding backup statistics.
; C=donor, B=owner survive s_node. Return carry/A=slot if detached.
w_evict:
    ; Root's head is its highest-index child (append then ascending reroot).
    ; Exclude ALL immediate root child owners as well as the entire active path.
    ; This also preserves their completeness for the next tree_prepare.
    LD HL,TREE+3
    LD A,(s_cur)
    CP (HL)
    JR NC,w_minready
    LD A,(HL)
w_minready:
    LD (w_slot),A
    LD B,255
w_evnext:
    DEC B
    LD A,(w_slot)
    CP B
    RET NC
    LD L,B
    CALL s_node_l
    BIT 7,(IY+2)
    JR NZ,w_evnext
    LD C,(IY+3)
    LD A,C
    OR A
    JR Z,w_evnext
    PUSH IY
    LD L,C
    CALL s_node_l
    BIT 3,(IY+0)
    JR NZ,w_evskip
    LD A,(IY+5)
    OR (IY+6)
    JR NZ,w_evskip
    LD A,(IY+4)
    POP IY
    LD (IY+3),A
    SET 3,(IY+1)
    LD A,C
w_recycled:
    SCF
    RET
w_evskip:
    POP IY
    JR w_evnext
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
    LD E,A ; D is already zero from DE=1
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
    LD (s_mp),HL
    LD HL,(s_left)
    DEC HL
    LD (s_left),HL
    LD A,H
    OR L
    RET