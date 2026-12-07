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

def build():
    for p in ('core.asm','search.asm','search_v2_params.inc','levels.asm','weights/model.bin'):
        if not (HERE/p).is_file():raise FileNotFoundError('Required genuine component: '+p)
    model=(HERE/'weights/model.bin').read_bytes()
    assert len(model)==1858 and model[:4]==b'ZPV1','Not the contracted trained ZPV1 export'
    (HERE/'model.inc').write_text('\n'.join('    defb '+','.join(map(str,model[i:i+16])) for i in range(0,len(model),16))+'\n')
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
''')
    binary,labels=assemble(HERE/'engine.asm',HERE/'engine')
    assert labels['entry']==ORIGIN and labels['image_end']==ORIGIN+binary.stat().st_size
    assert labels['image_end']<0x6800,'Native payload crosses protected workspace'
    assert binary.read_bytes()[labels['MODEL']-ORIGIN:]==model
    report={'origin':ORIGIN,'end':labels['image_end'],'native_bytes':binary.stat().st_size,'model_bytes':len(model),'model_sha256':sha(HERE/'weights/model.bin'),'binary_sha256':sha(binary),'labels':labels,'sources':{p:sha(HERE/p) for p in ['platform.inc','reserve.asm','video.asm','render.asm','core.asm','search.asm','search_v2_params.inc','levels.asm','model.inc','engine.asm']}}
    (HERE/'native-build.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({k:v for k,v in report.items() if k not in ('labels','sources')},indent=2))
    return report

if __name__=='__main__':build()
