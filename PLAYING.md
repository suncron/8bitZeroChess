# Playing ZX81 Mini-AZ

For loading instructions, see [LOADING.md](LOADING.md).

You start as White. Enter a move such as `E2E4` and press NEW LINE. The computer then replies. Use uppercase commands without spaces.

The board always shows White at the bottom. Black pieces appear in inverse video. Above the move list, the program shows whose turn it is and which side you are playing. The last three numbered move rows have separate White and Black columns.

## Moves and controls

| Input | Action |
|---|---|
| `E2E4` | Play a move. To castle, enter the king's move, such as `E1G1` or `E1C1`. |
| `E7E8N` | Promote to a knight. Use `N`, `B`, `R` or `Q` to choose the piece. Without a letter, promotion is to a queen. |
| NEW LINE on its own, or `AUTO` | Let the computer play one move for the side whose turn it is. You then take over the other side. The program waits for your next command. |
| `X` | Swap sides with the computer. If it is now the computer's turn, it plays before the next prompt. |
| `U` | Take back the last move. You can undo once; you must play another move before undoing again. |
| `1` to `9` | Change the thinking level. This does not make a move. |
| `D` | Claim a draw by threefold repetition or the 50-move rule, when the position allows it. |
| `DF3G1` | Announce `F3G1` and claim a draw. The move is played even if the draw claim is rejected. For a D-file move such as `D2D4`, enter `DD2D4` to announce it with a draw claim. |
| `S` | Stop the program. Use `RUN` on the ZX81 to start a new game. |

After Undo, the program waits for your command instead of making an automatic reply. You can enter a different move, press NEW LINE to let the computer move, or use `X` to swap sides.

After a game ends, you can still use `U`, `X` or `S`. To start a new game, use `S` followed by `RUN`.

Enter commands when the input prompt appears. Commands do not interrupt the computer while it is thinking.

## Thinking levels

| Level | Approximate thinking time per move |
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

## Reading the search display

- `SIM` is the number of search passes the computer completed for its last move.
- `DEPTH` is the length of the longest line it examined, in halfmoves. A move by White or Black counts as one halfmove. Different lines can be examined to different depths.

These numbers appear after the search finishes; they are not a live progress display.

A new game, a move you make yourself or an opening-book move shows `SIM 0 DEPTH 0`. An invalid command or a change of level leaves the previous numbers on screen. Undo resets them to zero.

[Back to the project overview](README.md).
