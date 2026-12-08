; Position-sensitive simulation budgets for all nine levels.
; All core/NN/tree capacities and the trained model remain unchanged.
; API+66 level, +67 pieces, +68 mobility, +69..70 denominator, +71 request high.
; Unit remains8192 Z80 T-states; fitted common overhead H=2.386703376826005s.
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
    ; Selected sparse pawn/minor branch: D=30+P.
    LD DE,30
    JR Z,level_add_base
level_sliders:
    ; Selected sparse rook/queen branch: D=20+P+M.
    LD DE,20
    JR level_with_mobility
level_large:
    ; Selected dense branch (P>=9): D=15+P+M.
    LD DE,15
level_with_mobility:
    ADD HL,DE
    LD A,(API+68)
    LD E,A
    LD D,0
level_add_base:
    ADD HL,DE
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
    DEFW 3049,6399,9746,19799,29849,59994
; Keep initial BASIC VARS at0x6700. ROM09C3 updates moving pointers high-byte
; first; crossing66FF after RAMTOP reservation otherwise presents a transient
; STKEND=67xx above the live CPU stack. Preserve the strict opcode audit.
level_rom_alignment:
    DEFS 0 ; statistics successor measured ROM stack collision with old padding