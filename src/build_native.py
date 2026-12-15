"""Deterministic native assembly. Missing components fail, never use stale binaries."""
from pathlib import Path
import hashlib,json,os,subprocess,re
from validate_model import validate
HERE=Path(__file__).resolve().parent
ORIGIN=16514

def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()

def assemble(source,stem):
    source=Path(source).resolve();stem=Path(stem).resolve()
    binary=stem.with_suffix('.bin');mapping=stem.with_suffix('.map');listing=stem.with_suffix('.lst')
    for p in (binary,mapping,listing):
        if p.exists():p.unlink()
    cmd=['uv','tool','run','--from','pyz80==1.3.0','pyz80','--obj='+str(binary),'--mapfile='+str(mapping),'--lstfile='+str(listing),str(source)]
    env=dict(os.environ);env.pop('PYTHONPATH',None)
    proc=subprocess.run(cmd,cwd=source.parent,env=env,capture_output=True,text=True)
    if proc.returncode:raise RuntimeError(proc.stdout+'\n'+proc.stderr)
    labels={}
    for line in mapping.read_text().splitlines():
        address,name=line.split('=',1);labels[name]=int(address,16)
    stem.with_suffix('.labels.json').write_text(json.dumps(labels,indent=2)+'\n')
    return binary,labels

def model_payload():
    """The shipped Z80 DEFB include is the build authority."""
    data=bytearray()
    for line in (HERE/'model.inc').read_text(encoding='ascii').splitlines():
        text=line.split(';',1)[0].strip()
        if not text:continue
        directive,values=text.split(None,1)
        if directive.lower()!='defb':raise ValueError('model.inc must contain literal DEFB bytes only')
        data.extend(int(v.strip(),0) for v in values.split(','))
    model=bytes(data)
    validate(model)
    return model

def build():
    for p in ('core.asm','search.asm','continuation.asm','widening.asm','search_v2_params.inc','levels.asm','input.asm','ponder.asm','book.asm','model.inc'):
        if not (HERE/p).is_file():raise FileNotFoundError('Required genuine component: '+p)
    model=model_payload()
    config=json.loads((HERE/'level_config.json').read_text())
    assert config['model_format_version']==7 and config['model_bytes']==1529
    assert config['expected_model_sha256']==hashlib.sha256(model).hexdigest(), 'Model include is not the pinned export'
    (HERE/'engine.asm').write_text('''    org 16514
    include "platform.inc"
entry:
    JP api_entry
basic_entry:
    PUSH AF
    PUSH HL
    LD A,(0x4007)
    CP 55
    JR Z,basic_illegal_entry
    AND 7
    ADD A,basic_command_table-0x4000
    LD L,A
    LD H,0x40
    LD A,(HL)
    LD (API),A
    POP HL
    POP AF
    CALL api_entry
    PUSH AF
    LD A,(API)
    JR basic_route
basic_illegal_entry:
    PUSH DE
    LD C,32
    JR basic_illegal
basic_input_table:
    ; CMD9/12 actions 0..6: redraw, search, STOP, side-switch, pause, illegal, INPUT
    DEFB 29,46,38,42,42,55,35
basic_command_table:
    DEFB 7,12,7,0,9,7,11,7
basic_route:
    CP 9
    JR Z,basic_input_action
    CP 12
    JR Z,basic_input_action
    PUSH HL
    PUSH DE
    LD A,(0x4007)
    LD D,A
    LD E,C
    LD C,29
    CP 27
    JR Z,basic_route_done
    LD A,E
    OR A
    JR NZ,basic_status
    LD A,D
    CP 46
    JR Z,basic_route_done
    LD C,32
    CP 42
    JR NZ,basic_side
    LD A,(API+117)
    CP 3
    JR NZ,basic_route_done
basic_side:
    LD A,(API+114)
    OR A
    JR Z,basic_route_done
    LD C,46
    JR basic_route_done
basic_status:
    LD C,32
    CP 4
    JR NZ,basic_terminal
    LD A,D
    CP 46
    JR NZ,basic_route_done ; row already blank after render_board
basic_illegal:
    LD HL,basic_illegal_text
    LD DE,236
    LD B,7
    JR basic_message
basic_terminal:
    DEC A
    LD L,A
    ADD A,A
    ADD A,A
    ADD A,A
    ADD A,L
    LD E,A
    LD D,0
    LD HL,basic_terminal_text
    ADD HL,DE ; full address: message table may straddle a page
    LD DE,244
    LD B,9
basic_message:
    PUSH BC
    EX DE,HL
    LD BC,(0x400C)
    ADD HL,BC
    EX DE,HL
    POP BC
basic_message_loop:
    LD A,(HL)
    LD (DE),A
    INC HL
    INC DE
    DJNZ basic_message_loop
basic_route_done:
    POP DE
    POP HL
    JR basic_result
basic_input_action:
    PUSH HL
    LD A,basic_input_table-0x4000
    ADD A,C
    LD L,A
    LD H,0x40
    LD C,(HL)
    POP HL
basic_result:
    POP AF
    LD A,C
    RET
api_entry:
    push iy
    push ix
    push af
    push de
    push hl
    call reserve_stack
    call video_begin
    call dispatch
    call video_end
    pop hl
    pop de
    jr z,entry_without_video
    pop af
    pop bc
    jr entry_restored
entry_without_video:
    pop af
    pop ix
entry_restored:
    pop iy
entry_result:
    push af
    xor a
    ld (t_mode),a
    ld a,(API)
    cp 12
    jr z,entry_input_return
    cp 9
entry_input_return:
    ld a,(API+117)
    jr z,entry_return
    ld a,(API+1)
entry_return:
    ld c,a
    pop af
    ld a,c
    ld b,0
    ret
dispatch:
    xor a
    ld (t_mode),a
    ld a,2
    ld (t_version),a
    ld a,(API)
    cp 13
    jr nc,dispatch_invalid
    add a,a
    ld hl,dispatch_table
    add a,l
    ld l,a
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    jp (hl)
dispatch_table:
    defw core_init,root_gen,core_try,mcts_search,dispatch_nn,core_claim
    defw book_budget,render_board,core_game_undo,input_move,input_best_commit,frontend_turn,ponder_input
dispatch_invalid:
    ld a,5
    ld (API+1),a
    ret
dispatch_nn:
    call root_gen
    jp nn_evaluate
; Whole computer turn under one USR; existing component command ABI unchanged.
frontend_turn:
    call timer_begin
    call book_budget
    ld a,(API+119)
    ld hl,API+1
    or (hl)
    ret nz
    ld a,1
    call render_activity
    call mcts_search
    xor a
    call render_activity
    ld a,(API+1)
    or a
    ret nz
    jp input_best_commit
    include "reserve.asm"
    include "video.asm"
    include "ponder.asm"
    include "core.asm"
    include "search.asm"
    include "levels.asm"
    include "render.asm"
    include "input.asm"
    include "book.asm"
    include "gumbel.asm"
basic_illegal_text:
    DEFB 46,49,49,42,44,38,49
basic_terminal_text:
    DEFB 40,45,42,40,48,50,38,57,42 ; CHECKMATE
    DEFB 56,57,38,49,42,50,38,57,42 ; STALEMATE
    DEFB 41,55,38,60,0,0,0,0,0    ; DRAW
    DEFS 9                         ; blank (status 4)
    DEFB 42,55,55,52,55,0,0,0,0    ; ERROR
MODEL:
    include "model.inc"
image_end:
''')
    binary,labels=assemble(HERE/'engine.asm',HERE/'engine')
    assert labels['entry']==ORIGIN and labels['image_end']==ORIGIN+binary.stat().st_size
    assert labels['video_bridge'] & 255 not in (0x81, 0x8F), 'Video continuation low-byte collision'
    assert labels['image_end']<0x6CD8,'Native payload crosses protected workspace'
    assert binary.read_bytes()[labels['MODEL']-ORIGIN:]==model
    assert labels['book_white'] & 255 <= 223, 'Book row crosses a page'
    assert labels['core_back'] & 255 <= 248, 'Initial board table crosses a page'
    assert labels['MODEL']-labels['basic_terminal_text']==45
    assert labels['dispatch_table'] & 255 <= 230, 'Dispatch table crosses a page'
    report={'origin':ORIGIN,'end':labels['image_end'],'native_bytes':binary.stat().st_size,'model_bytes':len(model),'model_sha256':hashlib.sha256(model).hexdigest(),'binary_sha256':sha(binary),'labels':labels,'sources':{p:sha(HERE/p) for p in ['basic_compaction.py', 'book.asm', 'build_native.py', 'build_p.py', 'continuation.asm', 'core.asm', 'display_layout.py', 'input.asm', 'level_config.json', 'levels.asm', 'model.inc', 'validate_model.py', 'nn_v7.asm', 'platform.inc', 'render.asm', 'reserve.asm', 'search.asm', 'search_v2_params.inc', 'tool_paths.py', 'ui.bas', 'video.asm', 'widening.asm', 'reuse.asm','gumbel.asm', 'ponder.asm']},'generated_sources':{'engine.asm':sha(HERE/'engine.asm')}}
    # Discover actual recursive INCLUDE ownership without fabricating EQU labels.
    edges=[];seen=set()
    def includes(name):
        if name in seen:return
        seen.add(name)
        for child in re.findall(r'(?im)^\s*include\s+"([^"]+)"', (HERE/name).read_text()):
            assert child in report['sources'], ('Unsealed INCLUDE',name,child)
            edges.append([name,child]);includes(child)
    includes('engine.asm')
    report['assembly_include_edges']=edges
    assert ['search.asm','reuse.asm'] in edges and ['engine.asm','gumbel.asm'] in edges and ['engine.asm','ponder.asm'] in edges
    assert ['search.asm','nn_v7.asm'] in edges
    assert len(report['sources'])==25
    report.update(arena_contract='packed12-moves2-v1',api_address=0x6D00,board_address=0x6D80,legal_moves_address=0x6E00,legal_move_bytes=2,legal_move_capacity=256,undo_address=0x7000,gumbel_scratch=[0x6CD8,40],tree_address=0x7400,ramtop_reserved=0x6CD8)
    config=json.loads((HERE/'level_config.json').read_text())
    report.update(level_count=config['level_count'],extra_level_multipliers=config['extra_level_multipliers'],targets_seconds=config['targets_seconds'],simulation_cap=config['simulation_cap'],tree_nodes=256,tree_node_bytes=12,maximum_depth=16,maximum_mcts_path_depth=15,tactical_probe_frame=[0x71A8,16],tactical_frame_region=[0x7189,27],level_calibration='See supplied RELEASE.json',runtime_timer=config.get('runtime_timer'))
    report.update(search_path_encoding='unsigned-byte-index-v2',search_path_region=[0x71c0,16],saturated_admission='deep-interior-one-recycled-unvisited-head-v1')
    report.update(model_format='ZPV1-v7',inputs=784,hidden=8,deep_widths=[8,8,8,8],policy_hidden_layers=5,value_hidden_layers=5,outputs=149,value_head=132,index_offset=16,template_offset=408,hidden_bias_offset=440,w2_offset=448,bias_offset=1044,layer2_mask_offset=1342,layer2_bias_offset=1358,layer3_mask_offset=1366,layer3_bias_offset=1382,layer4_mask_offset=1390,layer4_bias_offset=1406,layer5_mask_offset=1414,layer5_bias_offset=1430,value_weight_offset=1438,lut_offset=1446,lut_bytes=83,lut_implicit_suffix_ones=173,direction_deltas=[16,-16,1,-1,17,15,-15,-17,33,31,18,14,-14,-18,-31,-33],physical_output_regions={'heads_0_132':[0x7100,133],'heads_133_148':[0x73f0,16]},hidden_region=[0x73e0,8],hidden2_region=[0x73e8,8],hidden3_region=[0x71d8,8],hidden4_region=[0x73e8,8],hidden5_region=[0x71d8,8],pooled_region=[0x7185,4],board_cache_region=[0x71d0,8])
    (HERE/'native-build.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({k:v for k,v in report.items() if k not in ('labels','sources')},indent=2))
    return report

if __name__=='__main__':build()