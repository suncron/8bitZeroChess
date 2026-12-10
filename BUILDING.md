# Building MiniAZ

The `src/` directory contains the complete 23-file build-input closure, including the fixed deployment weights in `model.inc`. The build needs Python 3, uv with pyz80 1.3.0 available locally, and zxtools (`zxtext2p.exe` and `zxtool.exe`). Tool binaries and ROMs are not source-release assets.

Set `ZX81_TEST_TOOLS` to the external directory containing `zxtools/bin-win/`. From `src/`, run:

```bash
env -u PYTHONPATH PYTHONDONTWRITEBYTECODE=1 UV_OFFLINE=1 python -B -S build_p.py
```

This produces `engine.asm`, `engine.bin`, assembler listings and maps, `MINIAZ.p` and build reports. `MINIAZ.bas` is the converter listing; the runnable P-image contains the native payload in its REM line. `RELEASE.json` records hashes for the complete public source set. Check the rebuilt P/native hashes against its `build_spec.artifacts`.

## Memory and search

The native origin is 16514; the P-image embeds it at byte offset 121. RAMTOP is 0x6CD8, followed by 40 bytes of protected root-search state. The API starts at 0x6D00, board at 0x6D80, two-byte legal-move records at 0x6E00 and Undo at 0x7000. Neural outputs occupy 0x7100 (133 bytes) and 0x73F0 (16 bytes), with four hidden bytes at 0x7185. The tree starts at 0x7400 with 256 twelve-byte nodes. History capacity is 150 halfmoves; tactical continuation has a shared eight-child-edge allowance per simulation across its branches, within the overall 15-ply bound. It examines captures, promotions and all legal evasions when in check; an exhausted allowance is a cutoff, not a proof.

Root Gumbel selection samples up to eight distinct candidates without replacement, then applies 8→4→2 successive elimination with 1/2/4 rounds. Root candidates are resampled after 24 root edges. Nonroot selection remains PUCT. This is a bounded implementation inspired by the cited mctx algorithm, not a full Gumbel MuZero implementation.

## Thinking levels and inherited work

Levels 1–6 use elapsed ROM-frame targets corresponding to nominal 20, 40, 60, 120, 180 and 360 seconds. Level 7, 8 or 9 first measures the completed simulation count B6 at the level-6 boundary in that same search and position, then continues to `min(65535, B6 × 2)`, `min(65535, B6 × 4)` or `min(65535, B6 × 8)` respectively. The base is measured in the current call, not copied from another position or an earlier run. These are completed-count multipliers, not fixed 12/24/48-minute timers. Search cost, proofs and bounded resources can change the elapsed time.

SIM and DEPTH reset for each search call. Reused node visit counts are retained tree state, not extra completed simulations in that call. Ponder performs genuine search without committing a move; the first key ends it at a restored simulation boundary and clears the activity label while input acquisition continues. The typed character is retained.

## Display and verification

Foreground search renders the unchanged nine board rows plus `THINKING`, then uses a longer lower border. Input and pondering use the full 24-row display. The original ROM still drives frame timing; the level timer and search stop code are unchanged. The P-image is 11,255 bytes.

Original-ROM headless checks cover the actual raster and frame cadence, timed replies at levels 1 and 4, restoration of the full display, PONDER input, and two STOP/RUN cycles. The archive builds back to the exact P-file. No physical television check or full timing sweep was performed.
