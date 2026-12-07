# References and origins

## Search and evaluation

- **AlphaZero-style search:** Silver et al. describe a joint policy/value network and Monte Carlo tree search that combines move priors, evaluations and visit counts.[1]
  This project adapts that idea to a small Z80 policy/value search with integer PUCT selection. It is not an AlphaZero port and makes no claim to comparable playing strength.
- **NNUE principles from the Stockfish documentation:** sparse inputs, incrementally updated affine accumulators, integer quantization and clipped ReLU.[2]
  This implementation stores raw sums before clipping and updates them when features change. The `0..31` activation range is specific to this project.
  It is an independent adaptation, not a Stockfish port: it uses no Stockfish weights and does not promise compatibility with Stockfish network architectures or weight formats.
- **Terminal mate proofs:** Winands, Björnsson and Saito describe MCTS-Solver with separate proven win/loss values and their backpropagation.[4]
  Here, proofs start only from generated checkmate positions: a child lost for the opponent proves a win; a loss requires a complete child list in which every child is won for the opponent.
  A high network evaluation is not a mate proof. Leaves limited by memory or depth remain unproven. There is no draw-proof state or shortest-mate guarantee.

## Chess rules and project-specific adaptations

- **Rules reference:** the FIDE Laws of Chess (2023), particularly Article 3 for legal moves, castling, en passant and promotion; Article 5 for game endings; and Article 9 for repetition and move-count rules.[3]
  Threefold repetition and the 50-move rule permit a claim. Fivefold repetition and the 75-move rule end the game automatically, with checkmate on the last move taking precedence.[3]
  This is the rules reference, not a claim of complete tournament administration or FIDE certification.
- **Project-specific adaptations:** integer first-play urgency (FPU) with a reduction from the parent value, PUCT scaling and rounding, exact repetition checks across real history and the search path, and compact internal make/unmake records.
  These are not claims of copied external source code, and the memory layouts and numeric formats are not external standards.
  Search conservatively treats an available draw claim as a zero-valued leaf, rather than optimally solving the optional claim or assigning a mate proof.

## External build tools

- **zxtools / zxtext2p**, by Charlie Robson: converts a text representation of a ZX81 BASIC program to a `.P` file.[5]
- **pyz80 1.3.0**, by Andrew Collier and contributors: a Z80 cross-assembler.[6]

Obtain or install these tools separately from their original sources. Their binaries are not included in this release, and their own licences apply.

These references explain the ideas behind the implementation. They do not replace testing of the supplied program or establish its playing strength.

[1]: https://arxiv.org/abs/1712.01815
[2]: https://official-stockfish.github.io/docs/nnue-pytorch-wiki/docs/nnue.html
[3]: https://handbook.fide.com/chapter/E012023
[4]: https://dke.maastrichtuniversity.nl/m.winands/documents/uctloa.pdf
[5]: https://github.com/charlierobson/zxtools
[6]: https://pypi.org/project/pyz80/1.3.0

## Sources

[1] https://arxiv.org/abs/1712.01815 — Silver et al. (2017): Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm
[2] https://official-stockfish.github.io/docs/nnue-pytorch-wiki/docs/nnue.html — Stockfish Docs: NNUE
[3] https://handbook.fide.com/chapter/E012023 — FIDE: Laws of Chess (2023), Articles 3, 5 and 9
[4] https://dke.maastrichtuniversity.nl/m.winands/documents/uctloa.pdf — Winands, Björnsson and Saito (2008): Monte-Carlo Tree Search Solver
[5] https://github.com/charlierobson/zxtools — Charlie Robson: zxtools / zxtext2p
[6] https://pypi.org/project/pyz80/1.3.0 — Andrew Collier et al.: pyz80 1.3.0
