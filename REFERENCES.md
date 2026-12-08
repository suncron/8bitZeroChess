# References and origins

## Search and evaluation

- **Policy/value network and MCTS:** Silver et al., *Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm* (2017), describe learned move priors and position values guiding Monte Carlo tree search.[1] Mini-AZ uses a compact integer policy/value network and bounded Z80 PUCT search.
- **Incremental integer inference:** the Stockfish NNUE documentation describes sparse features, incrementally updated affine accumulators, quantization and clipped ReLU.[2] Mini-AZ updates raw board accumulators, adds position metadata and clips its four hidden activations to `0..31`.
- **Terminal win/loss propagation:** Winands, Björnsson and Saito, *Monte-Carlo Tree Search Solver* (2008), describe propagating proven outcomes separately from sampled evaluations.[4] Mini-AZ propagates generated checkmates and complete-child win/loss proofs through its search tree.
- **Teacher-guided training:** Hinton, Vinyals and Dean, *Distilling the Knowledge in a Neural Network* (2015), describe teacher–student training.[12] Mini-AZ's deployment weights were trained with quantization-aware policy/value distillation using Stockfish position analyses and move labels, with a material-focused refinement.[13]

Factorized from/to/promotion policy heads, ternary input weights, integer PUCT/FPU arithmetic, the ZPV1 version-2 format, compact make/unmake records and the opening table are Mini-AZ implementation choices. The raw network value is White-relative; the search uses side-to-move values.

## Rules and platform

- **Chess rules:** the FIDE Laws of Chess (2023), especially Articles 3, 5 and 9, cover legal moves and game endings, including repetition, move-count draws and checkmate precedence.[3]
- **ZX81 system variables:** Steven Vickers, *ZX81 BASIC Programming*, chapter 28, documents the FRAMES variable at address 16436.[7] Mini-AZ mixes frame timing with the Z80 refresh register for opening selection.
- **LFSR feedback:** Philip Koopman's *Maximal Length LFSR Feedback Terms* includes the 8-bit `B8` feedback used by the opening selector.[8][9]

## Build and cassette tools

- Charlie Robson's **zxtools / zxtext2p** converts textual ZX81 BASIC to a P-file; the build uses zxtool for native REM insertion and autostart.[5]
- Andrew Collier and contributors' **pyz80 1.3.0** assembles the Z80 sources.[6]
- Simon Holdsworth's **ZX81 Tape Utilities** generates the cassette waveform.[10]
- **zx81putil** provides P-file and WAV conversion utilities.[11]

## Sources

[1] https://arxiv.org/abs/1712.01815 — Silver et al. (2017): Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm
[2] https://official-stockfish.github.io/docs/nnue-pytorch-wiki/docs/nnue.html — Stockfish Docs: NNUE
[3] https://handbook.fide.com/chapter/E012023 — FIDE: Laws of Chess (2023)
[4] https://dke.maastrichtuniversity.nl/m.winands/documents/uctloa.pdf — Winands, Björnsson and Saito (2008): Monte-Carlo Tree Search Solver
[5] https://github.com/charlierobson/zxtools — Charlie Robson: zxtools / zxtext2p
[6] https://pypi.org/project/pyz80/1.3.0 — Andrew Collier et al.: pyz80 1.3.0
[7] https://worldofspectrum.net/ZX81BasicProgramming/chap28.html — Steven Vickers: ZX81 BASIC Programming, chapter 28
[8] https://users.ece.cmu.edu/~koopman/lfsr — Philip Koopman: Maximal Length LFSR Feedback Terms
[9] https://users.ece.cmu.edu/~koopman/lfsr/8.txt — Philip Koopman: 8-bit maximal-length LFSR feedback terms
[10] https://zx81stuff.org.uk/zx81/tapeutils/overview.html — Simon Holdsworth: ZX81 Tape Utilities
[11] https://github.com/mcleod-ideafix/zx81putil — ZX81 P-file / WAV conversion utility
[12] https://arxiv.org/abs/1503.02531 — Hinton, Vinyals and Dean (2015): Distilling the Knowledge in a Neural Network
[13] https://stockfishchess.org/ — Stockfish chess engine