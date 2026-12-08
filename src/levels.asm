; Position-sensitive, measured simulation budgets for nominal 20/40/60-second turns.
; All core/NN/tree capacities and the trained model remain unchanged.
; API+66 level, +67 pieces, +68 mobility, +69..70 denominator, +71 request high.
; One unit=8192 Z80 T-states. Includes a fitted fixed BASIC/commit/draw allowance.
level_budget:
    CALL root_gen
    LD A,(API+1)
    OR A
    RET NZ
    XOR A
    LD (API+114),A
    LD HL,BOARD
    LD B,128
    LD C,0
level_count:
    LD A,(HL)
    OR A
    JR Z,level_empty
    INC C
    AND 7
    CP 4
    JR C,level_empty
    CP 6
    JR NC,level_empty
    CP 5
    LD A,1
    JR NZ,level_material
    LD A,9
level_material:
    LD E,A
    LD A,(API+114)
    OR E
    LD (API+114),A
level_empty:
    INC HL
    DJNZ level_count
    LD A,C
    LD (API+67),A
    LD A,(API+12)
    CP 20
    JR NC,level_mobility
    LD A,20
level_mobility:
    LD (API+68),A
    LD L,C
    LD H,0
    LD A,C
    CP 9
    JR NC,level_large
    LD A,(API+114)
    AND 1
    JR NZ,level_sliders
    ; Sparse pawn/minor endings: D=25+5P.
    LD E,L
    LD D,0
    ADD HL,HL
    ADD HL,HL
    ADD HL,DE
    LD DE,25
    ADD HL,DE
    JR level_denominator
level_sliders:
    ; Sparse sliders with continuous display: D=15+3P+M+8(if any queen).
    LD E,L
    LD D,0
    ADD HL,HL
    ADD HL,DE
    LD A,(API+68)
    LD E,A
    ADD HL,DE
    LD DE,15
    ADD HL,DE
    LD A,(API+114)
    AND 8
    LD E,A
    LD D,0
    ADD HL,DE
    JR level_denominator
level_large:
    ; Remaining positions: D=-11+4P+floor(9M/4).
    ADD HL,HL
    ADD HL,HL
    PUSH HL
    LD A,(API+68)
    LD L,A
    LD H,0
    LD E,L
    LD D,0
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,DE
    SRL H
    RR L
    SRL H
    RR L
    POP DE
    ADD HL,DE
    LD DE,11
    OR A
    SBC HL,DE
level_denominator:
    LD (API+69),HL
    LD A,(API+66)
    CP 1
    JR C,level_default
    CP 10
    JR C,level_valid
level_default:
    LD A,1
    LD (API+66),A
level_valid:
    CP 7
    JR C,level_table_index
    LD A,6
level_table_index:
    DEC A
    ADD A,A
    LD E,A
    LD D,0
    LD HL,level_targets
    ADD HL,DE
    LD E,(HL)
    INC HL
    LD D,(HL)
    EX DE,HL
    LD DE,(API+69)
    SRL D
    RR E
    ADD HL,DE
    LD DE,(API+69)
level_divide:
    CALL s_div
level_done:
    LD A,(API+66)
    SUB 6
    JR C,level_nonzero
    JR Z,level_nonzero
    LD E,A
level_scale:
    SLA C
    RL B
    JR C,level_saturate
    DEC E
    JR NZ,level_scale
    JR level_nonzero
level_saturate:
    LD BC,65535
level_nonzero:
    LD A,B
    OR C
    JR NZ,level_store
    INC BC
level_store:
    LD A,C
    LD (API+16),A
    LD A,B
    LD (API+71),A
    ; root_gen established API+1=0; all intervening budget work preserves it.
    RET
level_targets:
    DEFW 1678,4066,6416,13137,19858,40068