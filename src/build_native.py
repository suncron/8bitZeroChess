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
    assert len(model)==1858 and model[:16]==bytes([90,80,86,49,2,4,16,3,133,0,0,4,31,0,0,0]),'Expected explicit ZPV1-v2 raw WHITE-value export'
    return model

def build():
    for p in ('core.asm','search.asm','search_v2_params.inc','levels.asm','input.asm','book.asm','model.inc'):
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
    jp z,book_budget
    cp 7
    jp z,render_board
    cp 8
    jp z,core_game_undo
    cp 9
    jp z,input_move
    cp 10
    jp z,input_best_commit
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
    report={'origin':ORIGIN,'end':labels['image_end'],'native_bytes':binary.stat().st_size,'model_bytes':len(model),'model_sha256':hashlib.sha256(model).hexdigest(),'binary_sha256':sha(binary),'labels':labels,'sources':{p:sha(HERE/p) for p in ['platform.inc','reserve.asm','video.asm','render.asm','input.asm','book.asm','core.asm','search.asm','search_v2_params.inc','levels.asm','model.inc','engine.asm']}}
    config=json.loads((HERE/'level_config.json').read_text())
    report.update(level_count=config['level_count'],extra_level_multipliers=config['extra_level_multipliers'],targets_seconds=config['targets_seconds'],simulation_cap=config['simulation_cap'],tree_nodes=256,tree_node_bytes=16,maximum_depth=15,level_calibration='See supplied RELEASE.json')
    (HERE/'native-build.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({k:v for k,v in report.items() if k not in ('labels','sources')},indent=2))
    return report

if __name__=='__main__':build()
