# MiniAZ r10

MiniAZ for the Sinclair ZX81 with a 16 KiB RAM expansion has updated neural-network weights. The selective-policy search, rules, controls and thinking-level targets are unchanged from the previous release. The P-file remains 11,260 bytes.

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC listing, Z80 sources, fixed deployment weights and build scripts.
- `RELEASE.json`: SHA-256 checksums for the distributed files and expected build outputs. See [Building](BUILDING.md) and [References](REFERENCES.md).

## Verification

The distributed sources reproduce the P-file, native payload and labels byte for byte. Original PAL ZX81 ROM tests covered cold boot, a book reply without tree search, timed non-book replies at levels 1 and 3, Undo, first-key cancellation of pondering, STOP/RUN, promotion, draw claims and rejection of an overlong input. The evaluator matched an independent integer implementation in eight positions. An independently refereed level-1 keyboard game reached a rules ending after 33 halfmoves. That was a functional test, not a playing-strength comparison. No physical ZX81 hardware test was performed.
