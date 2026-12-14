# MiniAZ r13

MiniAZ for the Sinclair ZX81 with a 16 KiB RAM expansion uses updated fixed neural-network weights. The search, controls, rules, tree capacity and thinking-level targets are unchanged. The P-file is 11,260 bytes.

- `MINIAZ.p`: ready-to-load program; see [Loading](LOADING.md) and [Playing](PLAYING.md).
- `MINIAZ.bas` and `src/`: readable BASIC and Z80 sources, fixed deployment weights and build tools.

## Verification

The enclosed sources rebuild the program, native executable and symbol map byte for byte. Original PAL ROM tests covered cold boot, book and timed non-book moves at levels 1 and 3, Undo, pondering interruption, STOP/RUN, promotion, draw handling and 30-character input. An independent integer evaluator matched all four hidden units and 149 outputs in eight positions. An independently refereed keyboard game reached a rules ending after 27 halfmoves. No physical hardware test was performed.

## Paired Z80 comparison

| Panel | Completed search passes per halfmove | Opponent | W–D–L | Points / scored | Unscored |
|---|---:|---|---:|---:|---:|
| 1 (cap 160) | 200 | r12 | 2–0–1 | 2/3 | 1 |
| 1 (cap 160) | 200 | r10 | 4–0–0 | 4/4 | 0 |
| 2 (cap 400) | 200 | r12 | 6–2–4 | 7/12 | 0 |
| 2 (cap 400) | 200 | r10 | 5–4–3 | 7/12 | 0 |
| 3 (cap 320) | 900 | r12 | 7–4–1 | 9/12 | 0 |
| 3 (cap 320) | 900 | r10 | 6–1–3 | 6.5/10 | 2 |

Capped games are unscored. These are colour-swapped head-to-head tests with fixed search work, not an Elo estimate or proof for every timed level. Panels are reported separately. Opening book and pondering were disabled in the strength comparisons.
