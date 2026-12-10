# MiniAZ

MiniAZ is a chess program for the Sinclair ZX81 with a 16 KiB RAM expansion. A compact neural network evaluates positions and guides a bounded tree search, with Gumbel selection at the root and PUCT below it.

Play either colour, swap sides or ask the computer to play one halfmove. The board keeps its orientation and shows the last three numbered fullmove rows. Castling, en passant, all four promotions and draw claims are supported, together with a one-halfmove Undo.

The fixed neural model has **784 inputs, 4 hidden units and 149 policy/value outputs**, stored in **1,781 bytes**. The search uses **256 twelve-byte nodes**, a maximum line depth of **15 halfmoves**, and a bounded tactical continuation. Compatible search subtrees can be reused after a move. Optional pondering searches while you consider your reply and starts switched off.

There are nine thinking levels. Levels 1–6 aim for roughly 20 seconds to six minutes; levels 7–9 request additional, position-dependent search work. While the computer thinks, the screen shows the board, its coordinates and `THINKING`. The full display returns with the reply, including the completed search passes and maximum reached depth. See the thinking-time targets and estimates before choosing a longer search.

[Loading on the ZX81](LOADING.md) · [Playing and thinking levels](PLAYING.md) · [Building from source](BUILDING.md) · [References](REFERENCES.md)

