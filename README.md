# ZX81 Mini-AZ

An experimental chess program for the **Sinclair ZX81 with 16 KiB RAM**. `MINIAZ.p` contains the BASIC interface, native Z80 engine and fixed network parameters in one loadable file. It needs no additional interpreter or separate weight file on the ZX81.

## Implemented features

- Letter-based board with coordinates and inverse-video black pieces.
- Board display remains visible during calculation through SLOW-compatible native routines.
- Legal move generation with check detection, castling, en passant and promotion to queen, rook, bishop or knight.
- Checkmate, stalemate, repetition and move-count rules; immediate draw claims and claims with an announced move. Basic dead-position detection covers king versus king, king and one minor piece versus king, and bishop-only positions where all bishops occupy the same square colour.
- Quantized policy/value network with 784 inputs, four hidden neurons and 133 outputs; 1858-byte ZPV1 parameter format.
- Integer PUCT tree search with up to 256 nodes and a depth of 15 plies, first-play urgency, terminal-based mate-proof propagation and search-path repetition detection.
- Incremental raw input accumulators and selective calculation of required policy outputs.
- Three levels with search budgets calibrated to approximately 20, 40 and 60 seconds. Actual time depends on the position; these are not general real-time guarantees.

See [REFERENCES.md](REFERENCES.md) for the ideas behind the implementation and its limitations. This is a small independent research implementation, not an AlphaZero or Stockfish port. It has no established playing-strength or Elo rating.

## Playing

Load `MINIAZ.p` into a ZX81 emulator configured with 16 KiB RAM. It starts automatically. After STOP, `RUN` starts a new game.

| Input | Action |
|---|---|
| `E2E4` | Enter a move in coordinate notation |
| `A7A8Q`, `A7A8R`, `A7A8B`, `A7A8N` | Choose a promotion piece; omitting the suffix selects a queen |
| Enter with no text | Let the engine play the current move |
| `1`, `2`, `3` | Select a level |
| `D` | Claim an available draw |
| `DE2E4` | Claim a draw with the announced move, if the rules permit it |
| `S` | Stop the program |

The human plays White; Black moves automatically. Board orientation stays fixed.

## Files

- `MINIAZ.p`: loadable program.
- `src/*.asm`, `src/*.inc`, `src/ui.bas`: matching Z80/BASIC sources, including embedded network parameters.
- `src/weights/model.bin`: fixed network parameters for an identical rebuild, **not a training checkpoint**.
- `src/build_native.py`, `src/build_p.py`, `src/basic_compaction.py`, `src/tool_paths.py`: build tools only; they do not train the network.
- [BUILD.md](BUILD.md): build instructions and dependencies.
- `RELEASE.json`: file hashes and program identity.

The repository contains no training software, optimizer states, checkpoints, training games, internal work reports or third-party ROM/emulator/tool binaries. The sources describe the supplied program, not planned features.

