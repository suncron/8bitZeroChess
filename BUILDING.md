# Building from source

## Requirements

The supplied helpers target **Windows with Git Bash**, Python 3 and `uv` on PATH. Obtain the external tools separately.

- `pyz80==1.3.0`, invoked by `build_native.py` through `uv tool run --from pyz80==1.3.0 pyz80`.
- [zxtools](https://github.com/charlierobson/zxtools), providing `zxtools/bin-win/zxtext2p.exe` and `zxtools/bin-win/zxtool.exe` beneath the directory named by `ZX81_TEST_TOOLS`.

The assembler must already be available in the local uv cache for an offline build. Otherwise uv may retrieve it; the scripts do not bundle it. Other operating systems require compatible converter executables and corresponding path adaptations; the current helper explicitly names Windows `.exe` files.

## Build

For example, if the external zxtools checkout is `C:/work/zx-tools/zxtools`, set the environment variable to its **parent directory**, not to `zxtools` or `bin-win`:

```bash
cd src
export ZX81_TEST_TOOLS='C:/work/zx-tools'
export UV_OFFLINE=1
export PYTHONDONTWRITEBYTECODE=1
env -u PYTHONPATH python -S build_p.py
```

This rebuilds the native engine, tokenizes the BASIC frontend and inserts the native bytes into line 1 REM. The resulting P-file autostarts at line 10. Building writes generated files inside `src`; it does not replace the supplied root `MINIAZ.p`.

`src/model.inc` is the canonical fixed model: literal `DEFB` bytes only. The builder parses its 1,781-byte ZPV1 version-3 payload and verifies that the assembled model region matches it.

### Required source files

```text
src/build_p.py
src/build_native.py
src/basic_compaction.py
src/display_layout.py
src/tool_paths.py
src/platform.inc
src/reserve.asm
src/video.asm
src/core.asm
src/search.asm
src/continuation.asm
src/widening.asm
src/search_v2_params.inc
src/levels.asm
src/render.asm
src/input.asm
src/book.asm
src/model.inc
src/ui.bas
src/level_config.json
```

`display_layout.py` compacts only trailing blank display cells into a 428-byte D_FILE, retaining 24 visual rows and both 32-cell bottom INPUT rows. The generated frontend wrapper adds command 11 for the combined computer turn (book/manual-seed query, real-clock search and commit) at BASIC line 610; commands 0–10 remain available.

`build_native.py` generates `engine.asm`, assembling those native includes at origin 16514. `input.asm`, `book.asm` and the supplied `level_config.json` are required for this release. The configuration records Timer-V2 FRAMES ticks, six lower-level real-clock targets, CMD6 manual seeds, actual-B6 high-level simulation multipliers and the 65,535-simulation ceiling. It contains deployment settings, not training software; old root-cost numerators are not runtime timing authority. No other Python packages are imported by the build helpers themselves; pyz80 runs separately through uv.

Generated outputs include `engine.asm`, `engine.bin`, `engine.map`, `engine.lst`, `engine.labels.json`, `native-build.json`, `MINIAZ.bas`, `MINIAZ.p`, `p-build.json` and the temporary insertion file `temp.q`. `MINIAZ.bas` contains a REM placeholder: tokenizing it alone is **not** a substitute for the complete build.

## Deployment model and lineage

The deployment weights combine the earlier Stockfish-teacher imitation and retained policy/value self-play lineage with quantization-aware distillation from Leela Chess Zero (LC0 0.32.1, BT3 network). The final 784/4/149 student learns legal-move search-visit preferences and White-relative values from the external teacher.

The fixed export was selected at update 24,000 from 190,612 completed updates during 900 seconds of quantization-aware training using four active CPU threads. The teacher supplied 5,120 labeled positions: 4,096 TRAIN and 1,024 HELDOUT. Positions were reused from the earlier position corpus, with disjoint games and encoded features between splits; the heldout is a regression set, not fresh validation. Teacher policies use completed child search visits, excluding in-flight work, with 256 requested visits, four search threads, the `cuda-fp16` backend and minibatch size 16. The deployment model is the selected checkpoint, not the last optimizer state.

`RELEASE.json` binds the export, teacher executable/network identities and final qualification scope. This package makes no Elo or general playing-strength improvement claim. Qualification is finite software observation, not physical-hardware or EAR-path certification. Neither the teacher nor training packages are required to rebuild the fixed program.

## Check the result

From `src`, compare the rebuilt image with the supplied root image:

```bash
sha256sum MINIAZ.p ../MINIAZ.p
cmp MINIAZ.p ../MINIAZ.p
```

Identical files must produce identical hashes, and `cmp` must exit successfully without output. `p-build.json` records the generated P-file hash, byte count and parsed model-payload hash; `native-build.json` records the native hash, addresses and source bindings. The expected model-payload hash is recorded in `RELEASE.json`; it is distinct from the hash of the textual include.

`RELEASE.json` records the supplied program, native image, model and cassette-audio identities. Model head 132 and API byte 21 use a White-relative value; the search converts fresh Black evaluations to the side-to-move perspective.
The 149 heads comprise the existing from/to/promotion policy factors, White-relative value at head 132 and 16 direction terms at heads 133–148. Outputs 0–132 remain at `0x6D00`; directions are stored separately at `0x6FF0`; hidden activations remain at `0x6D85`. The V3 compression stores 83 LUT bytes and reconstructs the remaining 173 entries as ones. The same complete rules, UI, tactical continuation, progressive widening and Timer-V2 controller accompany the LC0-distilled model.