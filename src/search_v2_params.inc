; Compile-time search controls. Quarter-unit PUCT: 4 is legacy 1x.
; Legal tuning grid: coefficient 1..8; reduction 0,8,16,32.
; Set all ENABLE/SOLVER/REPETITION=0, reduction=0, coefficient=4
; for the explicit legacy semantic control (same 24-bit precision).
S_V2_FPU_ENABLE: EQU 1
S_V2_FPU_REDUCTION: EQU 16
S_V2_PUCT_QUARTERS: EQU 4
S_V2_SOLVER: EQU 1
S_V2_REPETITION: EQU 1
