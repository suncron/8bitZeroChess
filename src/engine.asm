    org 16514
    include "platform.inc"
entry:
    push iy
    push ix
    push af
    push de
    push hl
    call reserve_stack
    call video_begin
    call dispatch
    call video_end
    jr z,entry_without_video
    pop hl
    pop de
    pop af
    pop bc
    pop iy
    jr entry_result
entry_without_video:
    pop hl
    pop de
    pop af
    pop ix
    pop iy
entry_result:
    ld a,(API+1)
    ld c,a
    ld b,0
    ret
dispatch:
    ld a,(API)
    or a
    jp z,core_init
    cp 1
    jp z,root_gen
    cp 2
    jp z,core_try
    cp 3
    jp z,mcts_search
    cp 4
    jr z,dispatch_nn
    cp 5
    jp z,core_claim
    cp 6
    jp z,level_budget
    cp 7
    jp z,render_board
    ld a,5
    ld (API+1),a
    ret
dispatch_nn:
    call root_gen
    jp nn_evaluate
    include "reserve.asm"
    include "video.asm"
    include "core.asm"
    include "search.asm"
    include "levels.asm"
    include "render.asm"
MODEL:
    include "model.inc"
image_end:
