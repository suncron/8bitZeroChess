# Building MiniAZ

`src/` contains all 23 build inputs, including the fixed deployment weights in `model.inc`. The build uses Python 3, uv with pyz80 1.3.0 already available locally, and zxtools. Set `ZX81_TEST_TOOLS` to the external directory containing `zxtools/bin-win/` (`zxtext2p.exe` and `zxtool.exe`). From `src/`, run:

```bash
env -u PYTHONPATH PYTHONDONTWRITEBYTECODE=1 UV_OFFLINE=1 python -B -S build_p.py
```

The builder emits the runnable `MINIAZ.p`, generated assembly, native binary and labels, BASIC converter listing and reports. The native payload starts at address 16514 and at P-file offset 121. The P-image is 11,272 bytes. `RELEASE.json` lists the exact source and distribution hashes. Compare your rebuilt P and native hashes with `build_spec.artifacts`.

## Search and display

The engine uses 256 twelve-byte nodes, a 15-halfmove depth bound and a bounded tactical continuation. Root Gumbel selection samples up to eight distinct candidates and narrows them in successive rounds; below the root, selection uses PUCT. The original ZX81 ROM supplies the clock. Levels 1–6 use elapsed frame targets; levels 7–9 extend the same search using the completed simulation count at the level-6 boundary, capped at 65,535.

Tactical evaluations compute just the value head when move policy is not needed. Dedicated full evaluations still return all 149 outputs. The engine also reduces the work spent checking and extending tactical lines.

Foreground search renders the nine board rows and `THINKING`, with the rest of the display in the border. Input and pondering use the full 24-row display. Original-ROM headless checks cover the board raster and frame cadence, timed replies at levels 1 and 4, and keyboard controls. The ZIP builds back to the exact P-file. No physical television check or full timing sweep was performed.
