; Exact ZPV1-v7 sparse integer inference. MODEL is an immutable build input.
s_api: EQU 0x6d00
s_board: EQU 0x6d80
s_moves: EQU 0x6e00
s_out: EQU 0x7100
s_hidden: EQU NN_POOLED ; 4 pooled policy lanes, ends before Q frames
n_raw: EQU NN_BOARD_CACHE ; 8 board-only signed bytes, between path and search scratch
n_h3: EQU NN_BOARD_CACHE+8 ; H3 scratch reused as final H5; outside board cache
n_acc: EQU NN_HIDDEN ; 8 working signed bytes, clipped in place
n_h2: EQU NN_HIDDEN+8 ; H2 scratch reused as final H4; ends before directions
n_mask: EQU 0x73f0 ; 16 direction outputs
n_cache: EQU s_api+72
n_sq: EQU s_api+104
n_output_mode: EQU s_api+105 ; 0=full, 1=Value only, 2=Value and lazy policy
n_bias: EQU s_api+106
n_remove: EQU s_api+108
n_new: EQU s_api+109
n_valid: EQU s_api+112
n_indexes: EQU MODEL+16
n_templates: EQU MODEL+408
n_b1: EQU MODEL+440
n_wp: EQU MODEL+448
n_bp: EQU MODEL+1044
n_layer2: EQU MODEL+1342
n_layer3: EQU MODEL+1366
n_layer4: EQU MODEL+1390
n_layer5: EQU MODEL+1414
n_wv: EQU MODEL+1438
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
n_begin:
    LD (n_output_mode),A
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
    ; All nibble indexes are valid. Check even inactive ternary templates.
    LD HL,n_templates
    LD B,32
n_vw1:
    LD A,(HL)
    RRCA
    AND (HL)
    AND 85
    JR NZ,n_error
    INC HL
    DJNZ n_vw1
    CALL n_check_bias8
    LD BC,596
    CALL n_check_weights
    JR n_vbp_start
n_error:
    LD A,1
    LD (s_api+36),A
    JP dispatch_invalid
n_validate_deep:
    LD B,8
n_vmask:
    LD A,(HL)
    INC HL
    AND (HL)
    JR NZ,n_bad_field
    INC HL
    DJNZ n_vmask
n_check_bias8:
    LD B,8
n_vbias8:
    LD A,(HL)
    ADD A,64
    CP 129
    JR NC,n_bad_field
    INC HL
    DJNZ n_vbias8
    RET
n_check_weights:
    LD A,(HL)
    ADD A,31
    CP 63
    JR NC,n_bad_field
    INC HL
    DEC BC
    LD A,B
    OR C
    JR NZ,n_check_weights
    RET
n_bad_field:
    POP HL
    JR n_error
n_vbp_start:
    LD B,149
n_vbp:
    LD E,(HL)
    INC HL
    LD A,(HL)
    INC HL
    ADD A,16
    CP 32
    JR C,n_vbp_ok
    JR NZ,n_error
    LD A,E
    OR A
    JR NZ,n_error
n_vbp_ok:
    DJNZ n_vbp
    CALL n_validate_deep
    CALL n_validate_deep
    CALL n_validate_deep
    CALL n_validate_deep
    LD BC,8
    CALL n_check_weights
    LD DE,n_lut
    LD BC,0x53ff ; 83 exact bytes, first 255
n_vlut:
    LD A,C
    CP (HL)
    JR NZ,n_error
    INC HL
    DEC B
    JR Z,n_seed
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
n_seed:
    LD HL,n_b1
    LD DE,n_raw
    LD (n_cache),DE
    LD BC,8
    LDIR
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
    LD A,1
    LD (n_valid),A
n_cached:
    LD HL,n_raw
    LD DE,n_acc
    LD (n_cache),DE
    LD BC,8
    LDIR
    XOR A
    LD (n_remove),A
    LD HL,768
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
    LD HL,781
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
    LD B,8
n_cliphidden:
    LD A,(HL)
    BIT 7,A
    JR NZ,n_hzero
    CP 32
    JR C,n_hstore
    LD A,31
    JR n_hstore
n_hzero:
    XOR A
n_hstore:
    LD (HL),A
    INC L
    DJNZ n_cliphidden
    LD HL,n_acc
    LD DE,n_h2
    LD IY,n_layer2
    CALL n_dense
    LD HL,n_h2
    LD DE,n_h3
    LD IY,n_layer3
    CALL n_dense
    LD HL,n_h3
    LD DE,n_h2
    LD IY,n_layer4
    CALL n_dense
    LD HL,n_h2
    LD DE,n_h3
    LD IY,n_layer5
    CALL n_dense
    CALL n_value
    LD (s_out+132),A
    LD (s_api+21),A ; white-relative in every path
    LD A,(n_output_mode)
    SUB 1 ; C distinguishes full (0) from search (2)
    RET Z ; value-only does not touch either policy span or the pool
    PUSH AF
    LD HL,n_h3
    LD DE,s_hidden
    LD B,4
n_pool:
    LD A,(HL)
    INC L
    ADD A,(HL)
    INC L
    SRL A
    LD (DE),A
    INC E
    DJNZ n_pool
    POP AF
    JR C,n_output_setup ; mode zero
    ; -128 reserved for missing lazy policy; do not overwrite value at 132.
    LD HL,s_out
    LD DE,s_out+1
    LD BC,131
    CALL n_invalidate
    LD HL,n_mask
    LD DE,n_mask+1
    LD C,15
n_invalidate:
    LD (HL),128
    LDIR
    RET
n_output_setup:
    LD BC,s_out
    LD IY,n_wp
    LD HL,n_bp
n_output_bias:
    LD (n_bias),HL
n_output:
    CALL n_dotstart
    LD (BC),A
    INC C
    RET Z
    LD A,C
    CP 132
    JR NZ,n_output
    LD BC,n_mask
    LD IY,n_wp+4*133 ; policy row 132 is intentionally ignored
    LD HL,n_bp+2*133
    JR n_output_bias
; HL -> 8 dense inputs on one page, DE -> distinct 8-byte output,
; IY -> 16 mask bytes followed by 8 signed biases. Each mask sum fits unsigned
; A (8*31=248). Widen both before subtracting and adding the signed bias;
; total can reach +/-312. No intermediate quantization or multiplication.
n_dense:
    LD B,8
n_drow:
    PUSH DE
    PUSH HL
    LD A,(IY+0)
    OR A
    CALL NZ,n_dsum
    LD E,A
    POP HL
    PUSH HL
    LD A,(IY+1)
    OR A
    CALL NZ,n_dsum
    LD C,A
    LD A,E
    SUB C
    LD L,A
    SBC A,A                 ; sign-extend the exact unsigned difference
    LD H,A
    ; Bias is at IY+8+B: IY = row base+2*i, B = 8-i.
    EX DE,HL
    PUSH IY
    POP HL
    LD A,B
    ADD A,8
    ADD A,L
    LD L,A
    JR NC,n_dbias
    INC H
n_dbias:
    LD A,(HL)
    EX DE,HL
    LD E,A
    LD A,E
    ADD A,A
    SBC A,A
    LD D,A
    ADD HL,DE
    LD A,H
    OR A
    JP M,n_dzero
    JR NZ,n_dmax
    LD A,L
    CP 32
    JR C,n_dstore
n_dmax:
    LD A,31
    JR n_dstore
n_dzero:
    XOR A
n_dstore:
    POP HL
    POP DE
    LD (DE),A
    INC E
    INC IY
    INC IY
    DJNZ n_drow
    RET
; A=mask, HL=input. Rotation keeps both sum and pointer in registers.
; Unselected lanes never read activation RAM. NMI owns IX and EXX bank.
n_dsum:
    LD C,A
    XOR A
    RRC C
    JR NC,n_dskip0
    ADD A,(HL)
n_dskip0:
    INC L
    RRC C
    JR NC,n_dskip1
    ADD A,(HL)
n_dskip1:
    INC L
    RRC C
    JR NC,n_dskip2
    ADD A,(HL)
n_dskip2:
    INC L
    RRC C
    JR NC,n_dskip3
    ADD A,(HL)
n_dskip3:
    INC L
    RRC C
    JR NC,n_dskip4
    ADD A,(HL)
n_dskip4:
    INC L
    RRC C
    JR NC,n_dskip5
    ADD A,(HL)
n_dskip5:
    INC L
    RRC C
    JR NC,n_dskip6
    ADD A,(HL)
n_dskip6:
    INC L
    RRC C
    JR NC,n_dskip7
    ADD A,(HL)
n_dskip7:
    RET
n_value:
    LD IY,n_wv
    LD HL,(n_bp+2*132)
    LD BC,n_h3
n_value_feature:
    LD A,(BC)
    LD E,(IY+0)
    CALL n_mul
    INC IY
    INC C
    LD A,C
    CP (n_h3+8) & 255
    JR NZ,n_value_feature
    JR n_quantize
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
n_quantize:
    ; Signed floor /16, saturated [-127,127]. Max abs sum is 11784.
    LD A,H
    ADD A,8
    CP 16
    JR NC,n_outoverflow
    LD A,H
    XOR L
    AND 15
    XOR L
    RLCA
    RLCA
    RLCA
    RLCA
    CP 128
    RET NZ
n_outoverflow:
    LD A,H
    ADD A,A
    SBC A,A
    XOR 127
    OR 1
    RET
; HL is the physical slot. Resolve its row and share the full dot kernel.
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
    LD DE,n_bp
    ADD HL,DE
    LD (n_bias),HL
    POP HL
    ADD HL,HL
    LD DE,n_wp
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
n_piecefeature:
    OR A
    RET Z
    DEC A
    BIT 3,A
    JR Z,n_white
    SUB 2
n_white:
    ; Multiply the piece plane by 64 using the two rotated fields.
    RRCA
    RRCA
    LD L,A
    AND 3
    LD H,A
    LD A,L
    AND 192
    LD L,A
    LD A,(n_sq)
    OR L
    LD L,A
; HL is a logical feature index. Preserve HL, BC and DE.
n_feature:
    PUSH HL
    PUSH BC
    PUSH DE
    LD C,L
    SRL H
    RR L
    LD DE,n_indexes
    ADD HL,DE
    LD A,(HL)
    BIT 0,C
    JR Z,n_even
    RRCA
    RRCA
    RRCA
    RRCA
n_even:
    AND 15
    ADD A,A
    LD L,A
    LD H,0
    LD DE,n_templates
    ADD HL,DE
    EX DE,HL
    LD HL,(n_cache)
    LD B,2
n_fbyte:
    LD A,(DE)
    INC DE
    LD C,A
    LD A,(n_remove)
    OR A
    JR Z,n_fpositive
    ; Swap +1 and -1 lane bits, preserving zero and lane order.
    LD A,C
    AND 85
    ADD A,A
    PUSH DE
    LD E,A
    LD A,C
    AND 170
    RRCA
    OR E
    LD C,A
    POP DE
n_fpositive:
    ; Four lanes per packed byte; unroll the hot make/unmake write barrier.
    RR C
    JR NC,n_fminus_0
    INC (HL)
n_fminus_0:
    RR C
    JR NC,n_fnext_0
    DEC (HL)
n_fnext_0:
    INC L
    RR C
    JR NC,n_fminus_1
    INC (HL)
n_fminus_1:
    RR C
    JR NC,n_fnext_1
    DEC (HL)
n_fnext_1:
    INC L
    RR C
    JR NC,n_fminus_2
    INC (HL)
n_fminus_2:
    RR C
    JR NC,n_fnext_2
    DEC (HL)
n_fnext_2:
    INC L
    RR C
    JR NC,n_fminus_3
    INC (HL)
n_fminus_3:
    RR C
    JR NC,n_fnext_3
    DEC (HL)
n_fnext_3:
    INC L
    DJNZ n_fbyte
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
    DEFB 90,80,86,49,7,8,16,5,149,0,0,4,31,16,8,8
n_lut:
    DEFB 255,206,204,170,154,136,119,102,86,85,84,67,52,51,50,34,35,33,18,18,33,17,17,16,17,16,1,1,1,1,16,0,1,0,1,0,16,0,0,0,0
search_nn_end:
