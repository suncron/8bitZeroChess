# Building from source

## Requirements

The verified build environment is **Windows with Git Bash**, Python 3 and `uv`. The build does not require PyTorch, NumPy or training packages.

- Z80 assembler: `pyz80==1.3.0`, invoked by the script as `uv tool run --from pyz80==1.3.0 pyz80`.
- Obtain [charlierobson/zxtools](https://github.com/charlierobson/zxtools) separately. The verified revision is `1880692667e80681a7773d65fe34009bed21ef5b`. The build uses `zxtools/bin-win/zxtext2p.exe` and `zxtools/bin-win/zxtool.exe`.
- A ZX81 ROM is not required for the build and is not included.

## Git Bash commands

If the external tools repository is at `C:/work/zx-tools/zxtools`, set `ZX81_TEST_TOOLS` to its **parent directory**, `C:/work/zx-tools`:

```bash
cd src
ZX81_TEST_TOOLS='C:/work/zx-tools' python build_p.py
```

If your environment sets an unrelated `PYTHONPATH`, remove it for this command:

```bash
env -u PYTHONPATH ZX81_TEST_TOOLS='C:/work/zx-tools' python build_p.py
```

The build creates `src/engine.bin`, an assembly listing and symbol map, `src/MINIAZ.p`, and local build manifests. It does not overwrite the supplied program in the repository root. The rebuilt P-file should be byte-identical to that program. Compare their hashes from the `src` directory:

```bash
sha256sum MINIAZ.p ../MINIAZ.p
```

You can also compare hashes with PowerShell's `Get-FileHash`.

`ui.bas` is the readable user interface. Tokenizing that BASIC listing alone does not include the native engine. `build_p.py` inserts the Z80 code and network parameters into the REM line to produce the complete program.

All required weights are included: the build converts `weights/model.bin` to `model.inc`. Rebuilding needs no training run, training data or training code. [REFERENCES.md](REFERENCES.md) lists the algorithmic references and external tools.

