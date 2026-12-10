"""Build a single loadable P-file with real native code/model inside line1 REM."""
from pathlib import Path
import hashlib,json,os,subprocess
from build_native import build,HERE,model_payload
from basic_compaction import compact_source,dense_source,START_LINE
from display_layout import compact_image
from tool_paths import TEST_TOOLS as OLD

def build_p(rebuild=True):
    if rebuild:build()
    native=(HERE/'engine.bin').read_bytes();ui=(HERE/'ui.bas').read_text(encoding='ascii')
    # Keep text conversion below the converter's line buffer limit. Its proven
    # binary-line insertion operation updates all moved system pointers.
    source,line_map=dense_source('1 REM A\n'+ui)
    text=compact_source(source)
    listing=HERE/'MINIAZ.bas';image=HERE/'MINIAZ.p';listing.write_text(text,encoding='ascii')
    subprocess.run([str(OLD/'zxtools/bin-win/zxtext2p.exe'),'-o',str(image),str(listing)],check=True,capture_output=True)
    data=image.read_bytes();off=16514-16393
    assert data[off]==38
    binary_line=b'\x00\x01'+(len(native)+2).to_bytes(2,'little')+data[120:121]+native+b'\x76'
    (HERE/'temp.q').write_bytes(binary_line)
    subprocess.run([str(OLD/'zxtools/bin-win/zxtool.exe'),str(image),'insert'],cwd=HERE,check=True,capture_output=True)
    subprocess.run([str(OLD/'zxtools/bin-win/zxtool.exe'),str(image),f'auto={START_LINE}'],check=True,capture_output=True)
    image.write_bytes(compact_image(image.read_bytes()))
    # The binary REM payload, not the printable placeholder, is the loadable listing.
    raw=image.read_bytes();assert raw[off:off+len(native)]==native
    report={'image_sha256':hashlib.sha256(raw).hexdigest(),'pfile_bytes':len(raw),'native_bytes':len(native),'native_origin':16514,'native_end':16514+len(native),'model_sha256':hashlib.sha256(model_payload()).hexdigest(),'ui_sha256':hashlib.sha256(ui.encode('ascii')).hexdigest(),'line_map':line_map,'ui_lines':len(ui.splitlines()),'placeholder_listing':True,'ui_numeric_compaction':True,'compiled_listing_sha256':hashlib.sha256(text.encode('ascii')).hexdigest(),'ramtop_reserved':0x6CD8}
    (HERE/'p-build.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2));return report
if __name__=='__main__':build_p()