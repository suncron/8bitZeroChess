# ZX81 Mini-AZ

Neural-network chess for the Sinclair ZX81 with a 16 KiB RAM expansion.

Mini-AZ combines a trained policy/value neural network with PUCT-guided Monte Carlo tree search. The policy supplies move preferences; the value output evaluates positions. The fixed model uses teacher-guided policy/value distillation with a material-focused refinement. A BASIC frontend provides the board and controls, with the chess engine implemented in embedded Z80 assembly.

## Engine

- Integer neural network with 784 inputs, 4 hidden units and 133 outputs.
- Fixed deployment model occupying 1,858 bytes, with ternary input weights.
- Sparse board features and NNUE-inspired incremental accumulator updates.
- PUCT search with a 256-node tree, 16 bytes per node, a depth cap of 15 plies and a simulation cap of 65,535 per search.
- Terminal mate propagation and repetition detection within the search.
- Small randomized opening book with direct replies.
- Piece-specific step/ray move generation and target-centric attack detection on a compact 0x88 board.

## Chess features

- Castling on both sides, en passant and promotion to queen, rook, bishop or knight.
- Checkmate, stalemate and material-based dead-position detection.
- Threefold-repetition and 50-move draw claims; automatic fivefold-repetition and 75-move draws.
- Play White or Black, switch sides, or ask the computer to play a single halfmove.
- Undo the last halfmove.

## Display

- Fixed-orientation board with file and rank coordinates.
- Inverse-video Black pieces.
- Board visible while the engine thinks.
- Three numbered fullmove rows with separate White and Black columns.
- `SIM`: completed simulations in the last real search; `DEPTH`: its maximum reached ply. Selective PUCT depth is not exhaustive minimax depth, and a simulation need not play out a complete game.

## Thinking levels

Nine levels select position-dependent search budgets. Levels 1–6 have these nominal thinking times:

| Level | Thinking time |
|---|---:|
| 1 | 20 seconds |
| 2 | 40 seconds |
| 3 | 1 minute |
| 4 | 2 minutes |
| 5 | 3 minutes |
| 6 | 6 minutes |

Levels 7, 8 and 9 use respectively **2×, 4× and 8× the simulation budget of level 6 for the same position**, up to the 65,535-simulation ceiling. They increase search work rather than imposing a fixed waiting time. Opening-book replies remain immediate.

## Loading and playing

`MINIAZ.wav` contains the cassette recording for loading through the ZX81's EAR input. Enter `LOAD ""`, press NEW LINE and play the recording at normal speed. The program starts after loading. `MINIAZ.p` is supplied for storage interfaces supporting ZX81 P-files.

- [Playing guide](PLAYING.md): move entry, controls, promotions, undo and draw claims.
- [Loading guide](LOADING.md): audio connection and loading instructions.

## Source and references

The package includes the matching BASIC and Z80 sources, fixed neural-network weights and build helpers.

- [BUILDING.md](BUILDING.md): building the program from source.
- [REFERENCES.md](REFERENCES.md): AlphaZero, PUCT, NNUE and ZX81 platform references.