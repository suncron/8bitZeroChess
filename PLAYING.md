# Playing MiniAZ

You start as White. Type a move such as `E2E4` and press NEW LINE. Use uppercase commands without spaces.

| Input | Action |
|---|---|
| `E2E4` | Play a move. To castle, enter the king's move, such as `E1G1`. |
| `E7E8N` | Promote to a knight. Use `N`, `B`, `R` or `Q`; no suffix means queen. |
| NEW LINE alone, or `AUTO` | Ask MiniAZ for one move, then take over the other side. |
| `X` | Swap sides. MiniAZ plays if it now has the move. |
| `U` | Take back the last halfmove and wait. Play another move before using Undo again. |
| `1`–`9` | Change the thinking level without making a move. |
| `P` | Toggle pondering. A new game starts with it off. |
| `D` | Claim an available threefold-repetition or 50-move draw on your turn. |
| `DF3G1` | Announce a move with a draw claim. The move is still played if the claim fails. Use `DD2D4` for a D-file move. |
| `S` | Stop. Use `RUN` to start a new game. |

After Undo, enter a different move, ask MiniAZ to move, or change sides. The board does not rotate. After a game ends, `U`, `X` and `S` remain available. Checkmate and stalemate end play. Fivefold repetition and 75 moves by each side without a pawn move or capture are automatic draws, with checkmate taking priority. MiniAZ recognises bare kings, king and one minor piece against a bare king, and bishop-only positions with all bishops on the same square colour. It takes an available draw claim on its own turn.

## Choosing a level

| Level | Nominal target |
|---|---|
| 1 | 20 seconds |
| 2 | 40 seconds |
| 3 | 1 minute |
| 4 | 2 minutes |
| 5 | 3 minutes |
| 6 | 6 minutes |

For an ordinary game, start at levels 1–3. Levels 7–9 request two, four or eight times the search passes completed in the six-minute base search of that position. Rough linear planning estimates are 12, 24 and 48 minutes; these are neither measured durations nor time limits. The cost of each pass varies, and a longer wait does not guarantee a better move.

Two examples measured with the original ZX81 ROM:

- Level 1: **64** completed passes in about **20 seconds** of search after `A2A3` from the starting position.
- Level 3: **173** completed passes in about **60 seconds** of search after `B2B3` on the next White turn.

These examples measure search time on those positions, not the entire turn or a guaranteed duration.

## Reading the display

During `THINKING`, the board and coordinates stay visible and the area below becomes border. When the reply appears, the full display returns. `SIM` counts completed search passes and `DEPTH` is the longest examined line in halfmoves. They describe the work just completed, not a strength rating. Undo clears the search figures. Captures appear with `X`, quiet moves with `-`, and promotions keep their piece suffix in the numbered move list.

With pondering enabled, MiniAZ searches without moving while it waits for your reply. The first key stops that search and clears `PONDER`; it still counts as part of your input. Compatible work can carry over after a normal move. Asking for an automatic move, explicitly changing sides, using Undo or starting a new game discards that work.

[Loading](LOADING.md) · [Overview](README.md)
