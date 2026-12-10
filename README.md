# ZX81 Mini-AZ

Neural-network chess for the Sinclair ZX81 with a 16 KiB RAM expansion.

Mini-AZ uses a small neural network to judge positions and guide its choice of moves. It explores promising continuations and checks tactical moves such as captures, promotions and ways out of check. The chess engine is written in Z80 assembly, with a BASIC program for the board and controls.

## Playing features

- Play White or Black, or switch sides during a game.
- Ask the computer to play one move, then take over the other side.
- Choose from nine thinking levels.
- Take back the last move.
- Castling, en passant and all four promotion choices.
- Checkmate, stalemate, dead positions and the usual repetition and move-count draw rules.
- A small opening book.

The board stays the same way round, with White at the bottom. Black pieces appear in inverse video. The board remains visible while the computer thinks, and the last three numbered move rows appear below it.

After a computer move, `SIM` shows how many search passes it completed. `DEPTH` shows the longest line it examined, measured in halfmoves. One halfmove is a move by either White or Black.

## Thinking levels

Levels 1–6 give the computer approximately the following thinking time per move:

| Level | Thinking time |
|---|---|
| 1 | 20 seconds |
| 2 | 40 seconds |
| 3 | 1 minute |
| 4 | 2 minutes |
| 5 | 3 minutes |
| 6 | 6 minutes |

### Levels 7–9: long searches

These levels increase the amount of searching instead of using a fixed thinking time. The following example shows how long a single move can take:

| Level | Thinking time in the example |
|---|---|
| 7 | 15 minutes 31 seconds |
| 8 | 34 minutes 33 seconds |
| 9 | 74 minutes 26 seconds |

These times were measured for the starting position with the opening book disabled for the test. They are examples, not fixed limits; other positions take different amounts of time.

Use levels 1–6 for regular play. Levels 7–9 are long-search options when you are willing to wait much longer for each move. They use the same search memory as the lower levels; extra time does not guarantee a better move.

## Engine specifications

- Neural network: 784 inputs, 4 hidden units and 149 outputs.
- Network size: 1,781 bytes.
- Search memory: up to 256 stored positions.
- Longest search line: up to 15 halfmoves. Other lines may be examined less deeply.
- Search limit: 65,535 passes per move.

## Loading and playing

`MINIAZ.wav` is the cassette recording for the ZX81's EAR input. Enter `LOAD ""`, press NEW LINE and play the recording at normal speed. The program starts after loading. `MINIAZ.p` is supplied for storage interfaces that support ZX81 P-files.

- [Playing guide](PLAYING.md): moves, controls, thinking levels and the search display.
- [Loading guide](LOADING.md): audio connection and loading instructions.

## Source and references

The package includes the matching BASIC and Z80 sources, fixed neural-network weights and build helpers.

- [BUILDING.md](BUILDING.md): rebuilding the program and technical details of the engine.
- [REFERENCES.md](REFERENCES.md): sources for the search methods, neural evaluation and ZX81 tools.
