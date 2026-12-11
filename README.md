# MiniAZ

MiniAZ plays chess on a Sinclair ZX81 with a 16 KiB RAM expansion. It uses a compact neural network to judge positions and guide its search. The r7 search reuses slots from unvisited branches when its 256-entry tree is full, so it can keep exploring new lines within the same memory budget. Its fixed model has 784 inputs, four hidden units and 149 move-policy and position-value outputs. The engine can keep useful work from the previous turn, and can look further into captures, promotions and replies to check.

Play either colour, swap sides midgame, ask MiniAZ to play one move, or take back the previous halfmove. The board keeps its orientation, with the three latest fullmove rows below it. Castling, en passant, four promotion choices and draw claims are supported.

Levels 1–6 aim for about 20 seconds to six minutes; levels 7–9 request additional work and their waits vary by position. The board remains visible while MiniAZ thinks. When it replies, the full display returns with the number of completed search passes and the deepest line examined. Optional pondering starts off.

[Load MiniAZ](LOADING.md) · [Play and choose a level](PLAYING.md) · [Build from source](BUILDING.md) · [References](REFERENCES.md) · [Release notes](RELEASE-NOTES.md)
