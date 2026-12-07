# Building from source

## Requirements

The supplied helpers target **Windows with Git Bash**, Python 3 and `uv` on PATH. Obtain the external tools separately; no tool binaries or ROM are included.

- `pyz80==1.3.0`, invoked by `build_native.py` through `uv tool run --from pyz80==1.3.0 pyz80`.
- [zxtools](https://github.com/charlierobson/zxtools), providing `zxtools/bin-win/zxtext2p.exe` and `zxtools/bin-win/zxtool.exe` beneath the directory named by `ZX81_TEST_TOOLS`.
- No PyTorch, NumPy, trainer, dataset, checkpoint, emulator or ZX81 ROM is required to build.

The assembler must already be available in the local uv cache for an offline build. Otherwise uv may retrieve it; the scripts do not bundle it. Other operating systems require compatible converter executables and corresponding path adaptations; the current helper explicitly names Windows `.exe` files.

## Build

For example, if the external zxtools checkout is `C:/work/zx-tools/zxtools`, set the environment variable to its **parent directory**, not to `zxtools` or `bin-win`:

```bash
cd src
export ZX81_TEST_TOOLS='C:/work/zx-tools'
env -u PYTHONPATH python build_p.py
```

This rebuilds the native engine, tokenizes the BASIC frontend and inserts the native bytes into line 1 REM. The resulting P-file autostarts at line 10. Building writes generated files inside `src`; it does not replace the supplied root `MINIAZ.p`.

`src/model.inc` is the canonical fixed model: literal `DEFB` bytes only. The builder parses its 1,858-byte ZPV1 payload and verifies that the assembled model region matches it. It does **not** export weights from a checkpoint or read `weights/model.bin`.

### Required source files

```text
src/build_p.py
src/build_native.py
src/basic_compaction.py
src/tool_paths.py
src/platform.inc
src/reserve.asm
src/video.asm
src/core.asm
src/search.asm
src/search_v2_params.inc
src/levels.asm
src/render.asm
src/input.asm
src/book.asm
src/model.inc
src/ui.bas
src/level_config.json
```

`build_native.py` generates `engine.asm`, assembling those native includes at origin 16514. `input.asm`, `book.asm` and the supplied `level_config.json` are required for this release. The configuration records the six target times and fixed budget coefficients; it contains deployment settings, not training software. No other Python packages are imported by the build helpers themselves; pyz80 runs separately through uv.

Generated outputs include `engine.asm`, `engine.bin`, `engine.map`, `engine.lst`, `engine.labels.json`, `native-build.json`, `MINIAZ.bas`, `MINIAZ.p`, `p-build.json` and the temporary insertion file `temp.q`. `MINIAZ.bas` contains a REM placeholder: tokenizing it alone is **not** a substitute for the complete build.

## Check the result

From `src`, compare the rebuilt image with the supplied root image:

```bash
sha256sum MINIAZ.p ../MINIAZ.p
cmp MINIAZ.p ../MINIAZ.p
```

Identical files must produce identical hashes, and `cmp` must exit successfully without output. `p-build.json` records the generated P-file hash, byte count and parsed model-payload hash; `native-build.json` records the native hash, addresses and source bindings. The expected model-payload hash is listed in [README.md](README.md); it is distinct from the hash of the textual include.

Byte-identical rebuilding establishes artifact reproducibility, not playing strength, timing, physical-hardware compatibility or complete runtime-memory safety. See [README.md](README.md) for the separately verified final-image runtime test scope.