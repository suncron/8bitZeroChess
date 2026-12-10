# Building MiniAZ

The `src/` directory contains the complete 23-file build-input closure, including the fixed deployment weights in `model.inc`. The build needs Python 3, uv with pyz80 1.3.0 available locally, and zxtools (`zxtext2p.exe` and `zxtool.exe`). Tool binaries and ROMs are not source-release assets.

Set `ZX81_TEST_TOOLS` to the external directory containing `zxtools/bin-win/`. From `src/`, run:

```bash
env -u PYTHONPATH PYTHONDONTWRITEBYTECODE=1 UV_OFFLINE=1 python -B -S build_p.py
```

This produces `engine.asm`, `engine.bin`, assembler listings and maps, `MINIAZ.p` and build reports. `MINIAZ.bas` is the converter listing; the runnable P-image contains the native payload in its REM line. `RELEASE.json` records the public source hashes separately from the original acquisition hashes. Check the rebuilt P/native hashes against its `build_spec.artifacts`.

## Memory and search

The native origin is 16514; the P-image embeds it at byte offset 121. RAMTOP is 0x6CD8, followed by 40 bytes of protected root-search state. The API starts at 0x6D00, board at 0x6D80, two-byte legal-move records at 0x6E00 and Undo at 0x7000. Neural outputs occupy 0x7100 (133 bytes) and 0x73F0 (16 bytes), with four hidden bytes at 0x7185. The tree starts at 0x7400 with 256 twelve-byte nodes. History capacity is 150 halfmoves; tactical continuation has a shared eight-child-edge allowance per simulation across its branches, within the overall 15-ply bound. It examines captures, promotions and all legal evasions when in check; an exhausted allowance is a cutoff, not a proof.

Root Gumbel selection samples up to eight distinct candidates without replacement, then applies 8→4→2 successive elimination with 1/2/4 rounds. Root candidates are resampled after 24 root edges. Nonroot selection remains PUCT. This is a bounded implementation inspired by the cited mctx algorithm, not a full Gumbel MuZero implementation.

## Thinking levels and inherited work

Levels 1–6 use elapsed ROM-frame targets corresponding to nominal 20, 40, 60, 120, 180 and 360 seconds. Level 7, 8 or 9 first measures the completed simulation count B6 at the level-6 boundary in that same search and position, then continues to `min(65535, B6 × 2)`, `min(65535, B6 × 4)` or `min(65535, B6 × 8)` respectively. The base is measured in the current call, not copied from another position or an earlier run. These are completed-count multipliers, not fixed 12/24/48-minute timers. Search cost, proofs and bounded resources can change the elapsed time.

SIM and DEPTH reset for each search call. Reused node visit counts are retained tree state, not extra completed simulations in that call. Ponder performs genuine search without committing a move; the first key ends it at a restored simulation boundary and clears the activity label while input acquisition continues. The typed character is retained.

## Verification scope

This revision changes only the fixed D_FILE header and former bottom coordinate row. File letters A-H are above the board and the colour legend is omitted. The 11,271-byte P-image, row widths, all row offsets and RAM allocations retain their sizes. Native code and the deployed model are byte-identical to the qualified source baseline.

Fresh checks cover raw D_FILE bytes, original-ROM cold boot, book/NEW LINE redraw, ponder toggle and first-key preservation, Undo, and STOP/RUN; unaffected board orientation, inverse pieces, ranks, history and statistics rows are compared byte-for-byte with the baseline. Non-UI engine qualification is inherited by exact code/model identity, not claimed as a new all-level or full-game run. Source-only archive rebuilding and dual-decoder cassette round trips are fresh. No GUI or physical-machine/EAR-path validation is claimed.
