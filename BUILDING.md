# Building MiniAZ

Use Windows with Git Bash, Python 3 and uv on `PATH`. Install or cache the external assembler in advance with `uv tool run --from pyz80==1.3.0 pyz80 --version`. Obtain the Windows binaries of [zxtools](https://github.com/charlierobson/zxtools/tree/1880692667e80681a7773d65fe34009bed21ef5b) separately. Set `ZX81_TEST_TOOLS` to an absolute directory under which both `zxtools/bin-win/zxtext2p.exe` and `zxtools/bin-win/zxtool.exe` exist. From `src/`, run:

```bash
env -u PYTHONPATH PYTHONDONTWRITEBYTECODE=1 UV_OFFLINE=1 python -B -S build_p.py
```

`src/` contains all 25 build inputs, including `model.inc` with the fixed deployment weights. The builder emits `src/MINIAZ.p`, generated assembly, native binary and labels, a BASIC converter listing and reports. The root `MINIAZ.p` is ready to run and is not a build input. The root `MINIAZ.bas` is the readable generated listing; its first line is a placeholder for the native payload the builder inserts. The image is 11,289 bytes; its 10,639-byte native payload starts at address 16514 and P-file offset 121. The ZPV1-v7 model has five hidden layers of eight units. The value head reads all eight units of the final layer; the policy head reads four inputs formed from pairs of those units. `RELEASE.json` lists the exact source, distribution and expected artifact hashes. The embedded model is the native binary from label `MODEL` to `image_end` (subtract the native origin to obtain binary offsets).

## Search and display

The engine uses 256 twelve-byte nodes. At capacity, selected childless interior positions can gain a new resident child by reclaiming an unvisited leaf elsewhere, without discarding visit statistics or proven results. Main tree traversal is bounded to 15 halfmoves; tactical continuation can reach the 16th. Root Gumbel selection samples up to eight distinct candidates and narrows them in successive rounds; below the root, selection uses PUCT. Tactical evaluations compute only the value head when move policy is not needed; full evaluations return all 149 outputs. During tree search the policy outputs are computed on demand and reused for that position; the public evaluator still exposes the full output vector.

On eligible childless nodes one move from the root, a bounded probe tests up to four legal checking replies. An actual checkmate is backed up as a proven win for the replying side; a miss proves nothing. Final selection keeps the tournament winner unless the opponent has a proven win there, in which case it can select another resident root move. This is not an exhaustive mate-in-one scan of every root candidate.

The ZX81 ROM supplies the clock. Levels 1–6 use elapsed frame targets; levels 7–9 extend the same search using the completed simulation count at the level-6 boundary, capped at 65,535. Foreground search displays the nine board rows and `THINKING`, with the rest of the screen in the border. Input and pondering use the full 24-row display.
