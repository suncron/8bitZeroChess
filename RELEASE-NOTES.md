# MiniAZ r9 — 2026-12-13

MiniAZ for the Sinclair ZX81 with a 16 KiB RAM expansion now ships with updated neural-network weights trained through self-play. Only the embedded model data changed in `MINIAZ.p`; the rules, search code, level settings, opening book and controls are unchanged.

## Files

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `src/`: BASIC and Z80 assembly, fixed model weights, and build scripts. See [Building](BUILDING.md) and [References](REFERENCES.md).
- `RELEASE.json`: SHA-256 checksums for the distributed files and expected build outputs.

## Verification

The distributed sources reproduce the P-file, native payload and symbol map byte for byte. Original PAL ZX81 ROM tests covered cold boot, a book reply without starting tree search, timed non-book replies at levels 1, 3 and 4, and Undo. The Z80 evaluator matched an independent integer implementation on all four hidden units and 149 outputs in eight positions. Physical ZX81 hardware was not tested.
