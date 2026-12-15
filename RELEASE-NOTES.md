# MiniAZ 8×5 — 2026-12-15

MiniAZ for the Sinclair ZX81 with a 16 KiB RAM expansion uses a compact fixed neural network with five hidden layers of eight units to guide chess search.

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC listing, Z80 and BASIC sources, fixed deployment weights and build scripts.
- `RELEASE.json`: SHA-256 checksums for the distributed files and expected build outputs.

## Verification

Headless tests on the original ZX81 ROM with 16 KiB RAM covered cold boot, opening-book play, Undo, STOP/RUN, first-key pondering cancellation, 40-character input and timed non-book turns at levels 1 and 3. An independent chess rules library replayed 11 legal commits across these checks. Levels 7–9 were selected on the ROM; their multiplier and cap arithmetic were checked separately on the Z80, without timing full searches at those levels. The archive sources rebuild the exact program, native payload and symbol map. Physical hardware and a complete keyboard game were not tested.
