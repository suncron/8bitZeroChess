# MiniAZ 8×5 — v7 model update

MiniAZ is a chess program for the Sinclair ZX81 with a 16 KiB RAM expansion. This update changes the fixed neural weights. The program logic, controls and thinking levels are unchanged.

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC listing, Z80 and BASIC sources, fixed deployment weights and build scripts.
- `RELEASE.json`: SHA-256 checksums for the distributed files and expected build outputs.

## Verification

Headless tests using the original ZX81 ROM and 16 KiB of RAM covered cold boot, opening-book play, Undo, STOP/RUN, first-key pondering cancellation, 40-character input and timed non-book turns at levels 1 and 3. A complete keyboard game was independently replayed for legality and its final outcome. Levels 7–9 were selected on the ROM; their search-count multipliers and cap were verified separately on the Z80, without timing full searches at those levels. The archive sources rebuild the exact program, native payload and symbol map. Physical hardware was not tested.
