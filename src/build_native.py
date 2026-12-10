"""Deterministic native assembly. Missing components fail, never use stale binaries."""
from pathlib import Path
import hashlib,json,os,subprocess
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
    """The shipped Z80 DEFB include is the build authority, not a training tree."""
    data=bytearray()
    for line in (HERE/'model.inc').read_text(encoding='ascii').splitlines():
        text=line.split(';',1)[0].strip()
        if not text:continue
        directive,values=text.split(None,1)
        if directive.lower()!='defb':raise ValueError('model.inc must contain literal DEFB bytes only')
        data.extend(int(v.strip(),0) for v in values.split(','))
    model=bytes(data)
    assert len(model)==1781 and model[:16]==bytes([90,80,86,49,3,4,16,3,149,0,0,4,31,0,0,0]),'Expected ZPV1-v3 direction-policy raw WHITE-value export'
    return model

def build():
    for p in ('core.asm','search.asm','continuation.asm','widening.asm','search_v2_params.inc','levels.asm','input.asm','book.asm','model.inc'):
        if not (HERE/p).is_file():raise FileNotFoundError('Required genuine component: '+p)
    model=model_payload()
    (HERE/'engine.asm').write_text('''    org 16514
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
    cp 9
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
    cp 12
    jr nc,dispatch_invalid
    add a,a
    ld l,a
    ld h,0
    ld de,dispatch_table
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    jp (hl)
dispatch_table:
    defw core_init,root_gen,core_try,mcts_search,dispatch_nn,core_claim
    defw book_budget,render_board,core_game_undo,input_move,input_best_commit,frontend_turn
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
    or a
    ret nz
    ld a,(API+1)
    or a
    ret nz
    call mcts_search
    ld a,(API+1)
    or a
    ret nz
    jp input_best_commit
    include "reserve.asm"
    include "video.asm"
    include "core.asm"
    include "search.asm"
    include "levels.asm"
    include "render.asm"
    include "input.asm"
    include "book.asm"
MODEL:
    include "model.inc"
image_end:
''')
    binary,labels=assemble(HERE/'engine.asm',HERE/'engine')
    assert labels['entry']==ORIGIN and labels['image_end']==ORIGIN+binary.stat().st_size
    assert labels['image_end']<0x6800,'Native payload crosses protected workspace'
    assert binary.read_bytes()[labels['MODEL']-ORIGIN:]==model
    report={'origin':ORIGIN,'end':labels['image_end'],'native_bytes':binary.stat().st_size,'model_bytes':len(model),'model_sha256':hashlib.sha256(model).hexdigest(),'binary_sha256':sha(binary),'labels':labels,'sources':{p:sha(HERE/p) for p in ['platform.inc','reserve.asm','video.asm','render.asm','input.asm','book.asm','core.asm','search.asm','continuation.asm','widening.asm','search_v2_params.inc','levels.asm','model.inc','engine.asm']}}
    config=json.loads((HERE/'level_config.json').read_text())
    report.update(level_count=config['level_count'],extra_level_multipliers=config['extra_level_multipliers'],targets_seconds=config['targets_seconds'],simulation_cap=config['simulation_cap'],tree_nodes=256,tree_node_bytes=16,maximum_depth=15,level_calibration='See supplied RELEASE.json',runtime_timer=config.get('runtime_timer'))
    report.update(model_format='ZPV1-v3',inputs=784,hidden=4,outputs=149,value_head=132,w2_offset=804,bias_offset=1400,lut_offset=1698,lut_bytes=83,lut_implicit_suffix_ones=173,direction_deltas=[16,-16,1,-1,17,15,-15,-17,33,31,18,14,-14,-18,-31,-33],physical_output_regions={'heads_0_132':[0x6D00,133],'heads_133_148':[0x6FF0,16]},hidden_region=[0x6D85,4])
    (HERE/'native-build.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({k:v for k,v in report.items() if k not in ('labels','sources')},indent=2))
    return report

if __name__=='__main__':build()
