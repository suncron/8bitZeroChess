; CMD6 ABI2: compact position-independent simulation SEED query.
; Actual CMD11 work is governed only by real FRAMES/backup boundaries.
; Former root-cost fields67..70 are zero/reserved; request16/71 stays functional.
level_budget:
    CALL root_gen
    LD A,(API+1)
    OR A
    RET NZ
    LD HL,0
    LD (API+67),HL
    LD (API+69),HL
    LD A,(API+66)
    DEC A
    CP 9
    JR C,level_valid
    LD A,1
    LD (API+66),A
    DEC A
level_valid:
    LD C,A
    CP 6
    JR C,level_table_index
    LD A,5
level_table_index:
    ADD A,A
    LD E,A
    LD D,0
    LD HL,level_targets
    ADD HL,DE
    LD E,(HL)
    INC HL
    LD D,(HL)
    EX DE,HL
    LD A,C
    SUB 5
    JR C,level_store
    CALL NZ,timer_scale_word
level_store:
    LD A,L
    LD (API+16),A
    LD A,H
    LD (API+71),A
    RET
level_targets:
    DEFW 32,64,96,192,288,576
    ; Integrated image alignment is qualified on actual ROM, not inherited.

; TIMER ABI1: formerly unused packed-snapshot tail; no NN/q/history alias.
; +74 phase0 off/1 elapsed/2 count, +75 ABI version, +76 start FRAMES,
; +78 target ticks, +80 captured B6, +82 stop reason0 manual/1time/2count/3cap,
; +84 elapsed low15 ticks. Only CMD11 arms phase1; CMD3 is fixed-count.
t_mode: EQU API+74
t_version: EQU API+75
t_start: EQU API+76
t_target: EQU API+78
t_base: EQU API+80
t_reason: EQU API+82
t_elapsed: EQU API+84
timer_begin:
    LD HL,(0x4034)
    LD (t_start),HL
    LD HL,0
    LD A,L
    LD (t_reason),A
    LD (t_base),HL
    LD (t_elapsed),HL
    LD A,(API+66)
    DEC A
    CP 9
    JR C,timer_valid
    XOR A
timer_valid:
    CP 6
    JR C,timer_index
    LD A,5
timer_index:
    ADD A,A
    LD E,A
    LD D,0
    LD HL,timer_targets
    ADD HL,DE
    LD E,(HL)
    INC HL
    LD D,(HL)
    LD (t_target),DE
    LD A,1
    LD (t_mode),A
    RET
; Z finish, NZ continue. Called ONLY after root simulation full backup.
timer_poll:
    LD A,(t_mode)
    DEC A
    JR NZ,timer_count
    LD HL,(t_start)
    LD DE,(0x4034)
    OR A
    SBC HL,DE
    RES 7,H
    LD (t_elapsed),HL
    LD DE,(t_target)
    OR A
    SBC HL,DE
    JR C,timer_count
    LD HL,(API+26)
    LD (t_base),HL
    LD A,(API+66)
    SUB 6
    JR C,timer_expired
    JR Z,timer_expired
    CALL timer_scale_word
timer_count_target:
    LD (API+126),HL
    LD A,2
    LD (t_mode),A
timer_count:
    LD HL,(API+26)
    LD DE,(API+126)
    OR A
    SBC HL,DE
    RET NZ
    LD A,(t_mode)
    OR A
    RET Z
    CP 1
    LD A,3
    JR Z,timer_reason
    LD A,2
    JR timer_reason
timer_expired:
    LD A,1
timer_reason:
    LD (t_reason),A
    XOR A
    RET
timer_scale_word:
    LD B,A
timer_shift:
    ADD HL,HL
    JR C,timer_saturate
    DJNZ timer_shift
    RET
timer_saturate:
    LD HL,65535
    RET
timer_targets:
    ; Measured SEARCH cadence50.338429Hz, calibration-only1s postlude seed.
    DEFW 956,1963,2970,5990,9011,18071
