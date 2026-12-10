; Exact ownership, not a hash: valid only INIT/search/committed-move chain.
r_valid: EQU s_api+86
r_reused: EQU s_api+87
r_inherited: EQU s_api+88
r_map: EQU s_moves
r_mark: EQU s_moves+256
tree_invalidate:
r_invalidate:
    XOR A
    LD (r_valid),A
    LD (r_reused),A
    LD HL,0
    LD (r_inherited),HL
    RET
tree_prepare:
r_prepare:
    XOR A
    LD (r_reused),A
    LD HL,0
    LD (r_inherited),HL
    LD A,(r_valid)
    OR A
    JR Z,r_fresh
    LD A,(TREE+1)
    AND 8
    JR NZ,r_fresh
    LD A,1
    LD (r_reused),A
    LD HL,(TREE+5)
    LD (r_inherited),HL
    RET
r_fresh:
    XOR A
    LD HL,TREE
    LD DE,TREE+1
    LD BC,3071
    LD (HL),A
    LDIR
    LD HL,1
    LD (s_api+30),HL
    LD IY,TREE
    ; Entire arena was zeroed above, including both root links.
    INC A
    LD (r_valid),A
    RET
; Exact statistics epoch reset before overflow. Structural flags/theorems stay.
; All child visits <= root visits, |sum| <=127*visits <2^23.
r_capacity:
    LD HL,(TREE+5)
    INC HL
    LD A,H
    OR L
    RET NZ
    LD HL,TREE+5
    LD B,0
    XOR A
r_zero_stats:
    LD (HL),A
    INC HL
    LD (HL),A
    INC HL
    LD (HL),A
    INC HL
    LD (HL),A
    INC HL
    LD (HL),A
    INC HL
    LD DE,7
    ADD HL,DE
    DJNZ r_zero_stats
    LD IY,0x8000 ; retain the old final IY value; no extra stack
    JP g_begin
; Post history_commit, before root_gen: MOVES dead, GAME_MOVES exact commit.
tree_advance:
r_advance:
    LD A,(r_valid)
    OR A
    RET Z
    LD A,(TREE+3)
    LD L,A
    LD H,0
 r_match:
    LD A,L
    OR A
    jr Z,r_invalidate
    LD (s_iter),HL
    CALL s_node
    LD A,(IY+0)
    AND 0x77
    LD B,A
    LD A,(GAME_MOVES)
    CP B
    JR NZ,r_next
    LD A,(IY+1)
    AND 0x77
    LD B,A
    LD A,(GAME_MOVES+1)
    CP B
    JR NZ,r_next
    LD A,(IY+2)
    AND 7
    LD B,A
    LD A,(GAME_MOVES+2)
    AND 7
    CP B
    JR Z,r_found
r_next:
    LD L,(IY+4)
    LD H,0
    JR r_match
r_found:
    ; s_iter old index; s_count next new index. Ascending allocation is
    ; topological (every descendant allocated after its parent).
    LD HL,r_mark
    LD DE,r_mark+1
    LD BC,255
    LD (HL),0
    LDIR
    LD HL,(s_iter)
    LD H,0x6f
    LD (HL),1
    LD HL,0
    LD (s_count),HL
r_scan:
    LD HL,(s_iter)
    LD H,0x6f
    LD A,(HL)
    OR A
    JR Z,r_scan_next
    LD HL,(s_iter)
    CALL s_node
    LD L,(IY+3)
    LD H,0
    CALL r_markchildren
    ; IY is dead until the next s_node; no restore is needed.
    LD HL,(s_iter)
    LD H,0x6e
    LD DE,(s_count)
    LD (HL),E
    PUSH DE
    INC DE
    LD (s_count),DE
    LD HL,(s_iter)
    CALL s_node
    ; s_node already returns the exact node pointer in HL and IY.
    POP DE
    PUSH HL
    EX DE,HL
    CALL s_node
    EX DE,HL
    POP HL
    LD BC,12
    LDIR
r_scan_next:
    LD HL,(s_iter)
    INC L
    LD (s_iter),HL
    JR NZ,r_scan
    LD HL,(s_count)
    LD (s_api+30),HL
    LD HL,0
    LD (s_iter),HL
r_fix:
    LD HL,(s_iter)
    CALL s_node
    LD E,(IY+3)
    CALL r_remap
    LD (IY+3),E
    LD E,(IY+4)
    CALL r_remap
    LD (IY+4),E
    LD HL,(s_iter)
    INC HL
    LD (s_iter),HL
    LD DE,(s_count)
    OR A
    SBC HL,DE
    JR NZ,r_fix
    XOR A
    LD (TREE+4),A
    ; Reclaimed slots must be zero: admission initializes only selected fields.
    LD HL,(s_count)
    CALL s_node
    LD A,H
    CP 0x80
    RET Z
    LD DE,0x7FFF
    EX DE,HL
    OR A
    SBC HL,DE ; BC = last address minus first, i.e. count minus one
    LD B,H
    LD C,L
    EX DE,HL
    LD D,H
    LD E,L
    INC DE
    LD A,B
    OR C
    LD (HL),0
    RET Z
    LDIR
    RET
r_markchildren:
    LD A,L
    OR A
    RET Z
    PUSH HL
    LD H,0x6f
    LD (HL),1
    POP HL
    CALL s_node
    LD L,(IY+4)
    LD H,0
    JR r_markchildren
r_remap:
    LD A,E
    OR A
    RET Z
    LD H,0x6e
    LD L,E
    LD E,(HL)
    RET ; only E is consumed; D is dead until the count load
