# MiniAZ r14

MiniAZ for the Sinclair ZX81 with a 16 KiB RAM expansion has updated fixed neural-network weights. It scales the root Gumbel perturbation table by 1/4 with integer rounding toward zero, retaining the same pseudorandom generator and sequential-halving method. Its chess rules, controls, tree capacity and thinking-level targets are unchanged. The P-file remains 11,260 bytes.

- `MINIAZ.p`: ready-to-load program. See [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC and Z80 sources, fixed deployment weights and build scripts.

## Verification

The Z80 engine legally committed a better move in each of six specific positions from an original Sargon III Level 1 game, at 900 completed simulations per decision. Each replay preserved the full preceding game history. The comparison used the strongest replies found by two bounded reference searches. This is a replay of decision positions, not a match win or a claim about all levels.

Original PAL ROM tests covered cold boot, book and timed non-book moves at levels 1 and 3, Undo, first-key pondering cancellation, STOP/RUN, promotion, draw handling and 30-character input. An independently refereed keyboard test game reached a rules ending after 33 halfmoves. An independent integer implementation matched all four hidden units and 149 outputs in eight positions. The sources reproduce the P-file, Z80 payload and labels byte for byte. Physical ZX81 hardware was not tested.
