# References and origins

These primary sources identify ideas used in the program, not equivalent implementations or evidence of playing strength.

## Search and evaluation

- **Policy/value network and MCTS:** Silver et al., *Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm* (2017), describe learned move priors and values guiding Monte Carlo tree search, with root visits providing a move policy.[1] This project adapts that architecture to a tiny integer network and bounded Z80 PUCT search; it is not an AlphaZero port or a claim to comparable strength.
- **Incremental integer inference:** the Stockfish NNUE documentation explains sparse features, incrementally updated affine accumulators, quantization and clipped ReLU.[2] This implementation reuses raw board accumulators before clipping and reapplies metadata separately. Its four hidden units, ternary input weights, `0..31` clipping and ZPV1 format are project-specific, not Stockfish architecture/weight compatibility. No Stockfish weights are supplied.
- **Terminal win/loss propagation:** Winands, Björnsson and Saito, *Monte-Carlo Tree Search Solver* (2008), describe proven outcomes propagated separately from sampled evaluations.[4] Here a generated checkmate can prove a loss, a child lost for the opponent can prove a win, and a loss requires a complete list of opponent-win children. Network saturation and depth/pool cutoffs do not prove mate; no draw-proof or shortest-mate claim is made.

Integer FPU reduction, PUCT scaling/rounding, factorized from/to/promotion logits, exact repetition over real history plus the hypothetical path, compact make/unmake records and the opening table are implementation choices. These citations do not establish an external origin for every line of code or numeric constant.

## Rules and platform

- **Rules reference:** the FIDE Laws of Chess (2023), especially Articles 3, 5 and 9, cover legal moves and game endings, including claimable threefold/50-move and automatic fivefold/75-move draws, with checkmate precedence on the last move.[3] The program does not implement full tournament administration, and its limited material-based dead-position detection is not a complete test for all dead positions.
- **ZX81 system variables:** Steven Vickers, *ZX81 BASIC Programming*, chapter 28, documents the two-byte FRAMES variable at address **16436** and its display-frame countdown.[7] The opening selector mixes its low byte with the Z80 refresh register after INPUT returns; this is timing variation, not a source of cryptographic entropy.
- **LFSR feedback:** Philip Koopman's *Maximal Length LFSR Feedback Terms* gives the right-shifting recurrence; its 8-bit table includes **B8**.[8][9] This project uses that feedback in an 8-bit Galois LFSR, repairs zero to one and rejects states 253–255 before mapping the remaining states to four choices. The book contents and rejection mapping are project-specific.

## External build tools

- Charlie Robson's **zxtools / zxtext2p** converts textual ZX81 BASIC to a P-file; the build also uses zxtool for native REM insertion and autostart.[5]
- Andrew Collier and contributors' **pyz80 1.3.0** is the Z80 cross-assembler used by the build.[6]

Obtain the tools separately from their original sources. Their binaries and a ZX81 ROM are not included. Tool licences apply to those tools independently; these references do not grant rights to third-party material.

## Cassette audio

The supplied WAV was generated with Simon Holdsworth's ZX81 Tape Utilities.[10] Its complete program SAVE area was decoded with that library and independently with `zx81putil`.[11] These checks establish software round-trip integrity, not loading reliability on physical hardware. Neither converter is required to rebuild the supplied P-file, and neither tool binary is included.

## Sources

[1] https://arxiv.org/abs/1712.01815 — Silver et al. (2017): Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm
[2] https://official-stockfish.github.io/docs/nnue-pytorch-wiki/docs/nnue.html — Stockfish Docs: NNUE
[3] https://handbook.fide.com/chapter/E012023 — FIDE: Laws of Chess (2023), Articles 3, 5 and 9
[4] https://dke.maastrichtuniversity.nl/m.winands/documents/uctloa.pdf — Winands, Björnsson and Saito (2008): Monte-Carlo Tree Search Solver
[5] https://github.com/charlierobson/zxtools — Charlie Robson: zxtools / zxtext2p
[6] https://pypi.org/project/pyz80/1.3.0 — Andrew Collier et al.: pyz80 1.3.0
[7] https://worldofspectrum.net/ZX81BasicProgramming/chap28.html — Steven Vickers: ZX81 BASIC Programming, chapter 28
[8] https://users.ece.cmu.edu/~koopman/lfsr — Philip Koopman: Maximal Length LFSR Feedback Terms
[9] https://users.ece.cmu.edu/~koopman/lfsr/8.txt — Philip Koopman: 8-bit maximal-length LFSR feedback terms
[10] https://zx81stuff.org.uk/zx81/tapeutils/overview.html — Simon Holdsworth: ZX81 Tape Utilities
[11] https://github.com/mcleod-ideafix/zx81putil — ZX81 P-file / WAV conversion utility