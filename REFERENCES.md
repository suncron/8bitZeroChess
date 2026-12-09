# References and origins

## Search and evaluation

- **Policy/value network and MCTS:** Silver et al., *Mastering Chess and Shogi by Self-Play with a General Reinforcement Learning Algorithm* (2017), describe learned move priors and position values guiding Monte Carlo tree search.[1] Mini-AZ uses a compact integer policy/value network and bounded Z80 PUCT search.
- **Incremental integer inference:** the Stockfish NNUE documentation describes sparse features, incrementally updated affine accumulators, quantization and clipped ReLU.[2] Mini-AZ updates raw board accumulators, adds position metadata and clips its four hidden activations to `0..31`.
- **Terminal win/loss propagation:** Winands, Björnsson and Saito, *Monte-Carlo Tree Search Solver* (2008), describe propagating proven outcomes separately from sampled evaluations.[4] Mini-AZ propagates generated checkmates and complete-child win/loss proofs through its search tree.
- **Deployment-model lineage:** The deployment weights are a host policy/value self-play continuation of the original Stockfish-guided, quantization-aware teacher-distilled model and its material-focused refinement, not a pure self-play-from-scratch AlphaZero model. In a finite native comparison against the initial model, the selected MID model scored 2 wins, 5 draws and 1 loss, while LAST scored 1 win, 4 draws and 3 losses, over eight completed games each at 128 simulations with book and noise disabled and four color-swapped starts. These results do not establish Elo or general strength superiority. The known Black tactical counterexample remains. The selected deployment generation is s1-u8584-1796798769603772600 at optimizer step 8584. The completed production run retained 15804 optimizer updates, 5097 completed games and 906226 recorded moves. Initial, selected and last model identities are recorded separately in RELEASE.json. Host self-play training does not establish native-search parity or improved playing strength.
- **Progressive unpruning:** Chaslot et al., *Progressive Strategies for Monte-Carlo Tree Search* (2008), describe gradually restoring search alternatives.[16] Mini-AZ admits additional policy-ranked legal children on revisits; its integer schedule `2 + floor(visits/4)`, capped by the legal count and available space, is a local engineering choice. Existing priors stay normalized against the complete legal list.
- **Tactical leaf continuation:** Stockfish's quiescence search illustrates extending tactical positions rather than immediately using a static estimate.[17] Mini-AZ implements its own bounded, iterative NN-evaluated continuation, with legal-list-order traversal, captures, en passant, all promotions and all legal evasions eligible in check. Its shared eight-edge allowance and 15-ply total bound can leave continuations unfinished; these returns are estimates and do not produce theorem flags.
- **Selectivity and proof scope:** Coulom discusses selectivity and backup in Monte-Carlo search.[18] Mini-AZ distinguishes incomplete child coverage from a complete legal set: one proven losing child can establish a winning action, but universal loss propagation requires every legal reply. Neural predictions and resource-cutoff estimates are not exact game-theoretic bounds.

Factorized from/to/promotion policy heads, ternary input weights, integer PUCT/FPU arithmetic, the ZPV1 version-2 format, compact make/unmake records and the opening table are Mini-AZ implementation choices. The raw network value is White-relative; the search uses side-to-move values.

## Move generation and attack detection

- **Piece-specific steps and rays:** Peter Jennings' original KIM-1 Microchess material describes single-step and sliding move traversal. Mini-AZ retains its own 0x88 occupancy board and complete special-move rules; it uses short movement-direction lists rather than testing every destination square.[14]
- **Target-centric attack inquiry:** Dan and Kathe Spracklen's *Sargon* (1978) describes finding attackers by scanning outward from the queried square. Mini-AZ uses that direction of inquiry for a boolean king-safety test while retaining its own legality and state-restoration paths.[15]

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
[14] https://benlo.com/microchess/Kim-1Microchess.html — Peter Jennings: original KIM-1 Microchess manuals and listing
[15] https://raw.githubusercontent.com/billforsternz/retro-sargon/fc5b6a51bd43b2c50411844608294a2a3dab722f/stages/sargon1.asm — Dan and Kathe Spracklen: Sargon (1978), modern reconstruction of the published book listing, fixed commit
[16] https://cris.maastrichtuniversity.nl/en/publications/progressive-strategies-for-monte-carlo-tree-search — Chaslot et al.: Progressive Strategies for Monte-Carlo Tree Search
[17] https://raw.githubusercontent.com/official-stockfish/Stockfish/4b89b17c5e566a946af4cb00b3ab149313214cc8/src/search.cpp — Stockfish: qsearch implementation, fixed source revision
[18] https://remi-coulom.fr/CG2006/CG2006.pdf — Rémi Coulom: Efficient Selectivity and Backup Operators in Monte-Carlo Tree Search