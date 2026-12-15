# MiniAZ

MiniAZ plays chess on a Sinclair ZX81 with a 16 KiB RAM expansion. A compact, fixed neural network judges positions and guides a search that can reuse work from the previous turn. The network has 784 inputs, five eight-unit hidden layers and 149 outputs. To spend more of the thinking time on exploring moves, the engine evaluates only the policy outputs its legal moves need. The search fits in 256 tree slots, recycling unvisited leaves to explore new lines when the tree fills. It looks further into forcing moves and can avoid a move when it has confirmed that the opponent can checkmate immediately.

Play either colour, swap sides midgame, ask MiniAZ to play one move, or take back the previous halfmove. The board keeps its orientation, with up to three numbered fullmove rows below it. Castling, en passant, four promotion choices and draw claims are supported.

Levels 1–6 aim for about 20 seconds to six minutes; levels 7–9 request additional work and their waits vary by position. The board stays visible while MiniAZ thinks. When it replies, the full display returns with the number of completed search passes and the deepest line examined. Optional pondering starts off.

[Load MiniAZ](LOADING.md) · [Play and choose a level](PLAYING.md) · [Build from source](BUILDING.md) · [References](REFERENCES.md) · [Release notes](RELEASE-NOTES.md)
