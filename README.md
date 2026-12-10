# ZX81 Mini-AZ

Neural-network chess for the Sinclair ZX81 with a 16 KiB RAM expansion.

Mini-AZ combines a trained policy/value neural network with PUCT-guided Monte Carlo tree search. The policy supplies move preferences; the value output evaluates positions. The deployment weights combine the earlier Stockfish-teacher imitation and retained policy/value self-play lineage with quantization-aware distillation from Leela Chess Zero (LC0 0.32.1, BT3 network). The final 784/4/149 student learns legal-move search-visit preferences and White-relative values from the external teacher. A BASIC frontend provides the board and controls, with the chess engine implemented in embedded Z80 assembly.

## Engine

- Integer neural network with 784 inputs, 4 hidden units and 149 outputs.
- Fixed ZPV1 version-3 deployment model occupying 1,781 bytes, with ternary input weights and an 83-byte stored exponential LUT followed by 173 implicit ones.
- Factorized from/to/promotion policy plus 16 learned direction terms (heads 133–148); head 132 is the White-relative value.
- Compact geometric direction classification: direct ray recognition and a bounded four-entry knight lookup, without an additional mutable buffer.
- Native output storage preserves heads 0–132 at `0x6D00`, adds direction heads at `0x6FF0`, and keeps four hidden activations at `0x6D85`.
- Sparse board features and NNUE-inspired incremental accumulator updates.
- PUCT search with a 256-node tree, 16 bytes per node, a depth cap of 15 plies and a simulation cap of 65,535 per search.
- Progressive widening of policy-ranked legal moves at nonroot nodes not in check: `min(legal_count, 2 + floor(node_visits / 4))`. Root and checked nodes eagerly admit the complete legal list when capacity permits. Priors use the complete legal-list denominator; incomplete-child coverage stays explicit.
- Bounded branching neural tactical continuation outside the persistent tree at capacity-blocked leaves: captures, en passant, all promotions and legal check evasions. A shared allowance of eight additional descents bounds each continuation within the 15-ply total limit.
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
- Compact 428-byte display file with 24 visual rows; omitted trailing blank cells preserve glyphs, inverse-video bits and fixed text columns.
- Inverse-video Black pieces.
- Board visible while the engine thinks.
- Three numbered fullmove rows with separate White and Black columns.
- `SIM`: completed simulations in the last real search; `DEPTH`: its maximum reached ply. Selective PUCT depth is not exhaustive minimax depth, and a simulation need not play out a complete game.

Tactical continuations use the neural value, with no static stand-pat while in check. Resource cutoffs remain estimates, not mate proofs. Incremental admission and bounded continuations increase available search coverage without claiming that every important variation is finished. One simulation may evaluate several positions.

## Thinking levels

Nine levels control real search work. Levels 1–6 have nominal whole-turn targets of **20, 40, 60, 120, 180 and 360 seconds**. On a normal computer turn (command 11), a book miss starts a real ROM FRAMES low-15-bit clock. The deadline is checked only after a complete simulation backup, never halfway through a simulation. Book replies remain immediate.

Levels 7–9 first perform the same 360-second level-6 prefix for the same position, capture its actual completed simulation count **B6**, then continue the **same initialized tree** to 2×, 4× or 8× B6, capped at 65,535 simulations. These are completed-simulation multipliers, not thinking-time multipliers. The same 256-node tree, 15-ply depth bound and neural evaluator apply at every level.

Manual native command 3 retains explicit fixed-count operation. Command 6 returns only manual seeds 32/64/96/192/288/576 (higher levels 1152/2304/4608); these query values are neither the timed turn's completed count nor actual B6.

## Loading and playing

`MINIAZ.wav` contains the cassette recording for loading through the ZX81's EAR input. Enter `LOAD ""`, press NEW LINE and play the recording at normal speed. The program starts after loading. `MINIAZ.p` is supplied for storage interfaces supporting ZX81 P-files.

- [Playing guide](PLAYING.md): move entry, controls, promotions, undo and draw claims.
- [Loading guide](LOADING.md): audio connection and loading instructions.

## Source and references

The package includes the matching BASIC and Z80 sources, fixed neural-network weights and build helpers.

- [BUILDING.md](BUILDING.md): building the program from source.
- [REFERENCES.md](REFERENCES.md): AlphaZero, PUCT, NNUE and ZX81 platform references.