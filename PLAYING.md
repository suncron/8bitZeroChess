# Playing MiniAZ

Start as White. Enter `E2E4` and press NEW LINE; the computer replies. Use uppercase commands without spaces.

| Input | Action |
|---|---|
| `E2E4` | Play a move. Castle using the king's move, such as `E1G1`. |
| `E7E8N` | Promote to a knight. Choose `N`, `B`, `R` or `Q`; no suffix means queen. |
| NEW LINE alone, or `AUTO` | Ask the computer to play one move, then take over the other side. |
| `X` | Swap sides. The computer plays if it now has the move. |
| `P` | Toggle pondering on or off; it starts off. |
| `U` | Take back the last move and wait for your next command. You cannot repeatedly undo without playing another move. |
| `1`–`9` | Change the thinking level without making a move. |
| `D` | Claim an available threefold-repetition or 50-move draw. |
| `DF3G1` | Announce a move with a draw claim. The move is played even if the claim fails. Use `DD2D4` for a D-file move. |
| `S` | Stop. Use `RUN` to start a new game. |

After Undo, enter a different move, ask the computer to move with NEW LINE or change sides with `X`. The board does not rotate. After a game ends, `U`, `X` and `S` remain available.

## Chess rules and endings

Moves must leave your king safe. Castling requires the appropriate unmoved king and rook, a clear path, and a king that is not in check or crossing an attacked square. En passant is available only on the next move after the opposing pawn's two-square advance. Promotions may be to queen, rook, bishop or knight, with or without capture.

Checkmate and stalemate end the game. Fivefold repetition and 75 moves by each side without a pawn move or capture are automatic draws, with checkmate taking priority. The program also recognises bare kings, king and one minor piece against a bare king, and bishop-only material with every bishop on the same square colour as dead positions. Use `D` to claim an available threefold-repetition or 50-move draw on your turn; the computer takes an available claim on its own turn. An announced-move claim uses `D` followed by the move as shown above.

## Choose your pace

| Level | Nominal thinking target |
|---|---|
| 1 | 20 seconds |
| 2 | 40 seconds |
| 3 | 1 minute |
| 4 | 2 minutes |
| 5 | 3 minutes |
| 6 | 6 minutes |

For an ordinary game, begin at a lower level. Higher settings give the search more work, but do not guarantee a better move. The opening book and the position affect the wait.

Levels 7–9 extend the search beyond the six-minute base. Their waits depend on the position and the cost of each search pass; they are not fixed minute settings. See the targets, estimates and work multipliers below.

`SIM` counts completed search passes. `DEPTH` is the longest examined line in halfmoves; one move by either colour is one halfmove. Neither is a position score or a strength rating.

## Pondering FAQ

- **How do I enable it?** Enter `P` and press NEW LINE. It starts OFF; a new game resets it to OFF.
- **When does it run?** When enabled, MiniAZ ponders after a computer reply, including a move requested with NEW LINE alone or `AUTO`, while waiting for the new human-to-move side. It does not ponder in terminal positions or on an Undo-paused computer turn.
- **Can I type immediately?** Yes. The first key safely stops search at a simulation boundary and clears `PONDER`; that character is retained. Finish the input normally.
- **Is the work reused?** After an ordinary human move, a compatible explored continuation and its statistics can be reused if that move is represented. Otherwise the tree is rebuilt. The 256-node tree cannot retain every branch.
- **What about NEW LINE alone or AUTO?** That request explicitly invalidates the existing tree: ponder work done before it is discarded for that request. After the computer makes its move, pondering resumes for the other side if enabled.
- **What else clears the tree?** Explicit side changes with `X`, Undo and a new game invalidate it.

## While you think

While `THINKING` is shown, you can still see the whole board and its coordinates. Below them, the screen is blank so the computer can spend more time searching. The move list and controls return when the search ends. Thinking targets are unchanged. With pondering enabled, `PONDER` means it is searching while waiting for your input. The first key stops that background search and clears `PONDER` before NEW LINE; the character still belongs to your input. Finish entering your command normally. `P` toggles the option again.

After a real move, MiniAZ retains a compatible continuation subtree when the played move is represented and its state matches. Otherwise it starts a fresh search. Reuse does not promise that every reply is already in memory.

`SIM` and `DEPTH` describe work completed in the current search call, not the next requested budget or visits inherited from a reused tree. They remain visible after the computer moves. Moves made without a search have no new search work to report. Undo clears the move statistics.

The recent-move panel keeps the last three fullmove rows in fixed White and Black columns. Captures use `X`, quiet moves use `-`, and promotions retain their piece suffix.

## Thinking-time targets

The configured targets below guide level selection; they are not measured response times for this release. Position, search-pass cost and bounded resources affect the wait.

- Level 1: nominal search target 20 seconds (not a measured response time).
- Level 2: nominal search target 40 seconds (not a measured response time).
- Level 3: nominal search target 60 seconds (not a measured response time).
- Level 4: nominal search target 120 seconds (not a measured response time).
- Level 5: nominal search target 180 seconds (not a measured response time).
- Level 6: nominal search target 360 seconds (not a measured response time).
- Level 7: 2× the same-position six-minute-base simulation count; elapsed time varies.
- Level 8: 4× the same-position six-minute-base simulation count; elapsed time varies.
- Level 9: 8× the same-position six-minute-base simulation count; elapsed time varies.

For a rough linear planning estimate from the six-minute base, allow about **12, 24 and 48 minutes** for levels 7, 8 and 9 respectively. These are extrapolations, not measured response times or fixed time limits; some positions take longer.

Levels 1–3 are useful starting points for shorter sessions. Levels 7–9 request more work after the six-minute base search. Their count multipliers do not guarantee equally exact wall-clock multipliers or stronger moves.

[Loading](LOADING.md) · [Overview](README.md)