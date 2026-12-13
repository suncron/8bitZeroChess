# MiniAZ r9 — selective policy

MiniAZ computes policy outputs on demand during tree search. The r9 neural weights, game controls and thinking-level targets are unchanged. The P-file uses 11,260 bytes for the Sinclair ZX81 with a 16 KiB RAM expansion.

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC listing, Z80 sources, fixed deployment weights and build scripts.
- `RELEASE.json`: SHA-256 checksums for the distributed files and expected build outputs. See [Building](BUILDING.md) and [References](REFERENCES.md).

## Verification

The new build used 21.9% fewer Z80 search cycles across 16 equal-work comparisons with r9. Legal scores, tree states and selected moves matched in those comparisons. At unchanged PAL ROM time targets, the tested position completed 75 instead of 57 search passes at level 1 and 252 instead of 193 at level 3. These figures measure search work, not playing strength.

Headless original-ROM checks covered boot, a book reply, timed non-book replies, Undo, first-key cancellation of pondering, STOP/RUN, promotion, draw claims and rejection of an overlong input. The sources reproduce the P-file, native payload, labels and BASIC listing byte for byte. No physical ZX81 hardware test was performed.
