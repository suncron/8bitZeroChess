# MiniAZ r7

- When the 256-entry search tree fills, MiniAZ can reclaim unvisited leaves to store and explore new continuations. Memory requirements remain 16 KiB on the Sinclair ZX81.
- The tactical search can examine a 16th halfmove. The limit for the main search tree and the nine thinking levels are unchanged.
- `MINIAZ.p` is the ready-to-load program. The ZIP also includes the complete BASIC and Z80 build sources, fixed deployment weights and English instructions.

## Verification

The exact release image was checked using the original PAL ZX81 ROM: timed play at levels 1 and 3, continued search after the tree filled, Undo, STOP/RUN, opening book and ponder cancellation. A clean rebuild from the ZIP reproduced the image byte for byte. No physical hardware test was performed.

In a fixed-work, headless Z80 match against r6, r7 won six games and lost one across four colour-swapped starts. One game reached the predeclared move limit and was not scored. Each engine move used 200 new simulations, with opening book and pondering off. This is a result for that match, not a claim about all levels or opponents.
