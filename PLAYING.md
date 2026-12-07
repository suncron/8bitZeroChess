# Playing ZX81 Mini-AZ

For loading instructions, see [LOADING.md](LOADING.md).

The fixed-orientation 8×8 letter board has White at the bottom, file/rank coordinates, normal White pieces and inverse-video Black pieces. Current side, human assignment and the last **four real halfmoves** are displayed in chronological order, grouped under standard fullmove numbers, for example `1. E2-E4 E7-E5`. Quiet moves use `-`; captures use `X`, for example `E4XD5`, including en passant. The standard ZX81 character set displays the capture marker in uppercase. Promotion suffixes are retained, for example `E7-E8Q` or `E7XD8Q`. If the retained window begins with Black, its first fragment uses `N... MOVE`. This display notation does not change move input: type `E2E4` without a separator. Search moves are never listed.

Enter uppercase commands without spaces, then press Enter:

| Input | Action |
|---|---|
| `E2E4` | Play a coordinate move. Castling uses king coordinates: `E1G1`, `E1C1`, or the corresponding Black move. |
| `E7E8N` | Promotion: append `N`, `B`, `R` or `Q`; an omitted suffix defaults to queen. |
| Empty input or `AUTO` | Play exactly one computer halfmove for the current side, then assign the human the new side-to-move and wait at INPUT. The board does not rotate. There is no second automatic reply. |
| `X` | Switch the assigned human color. The human initially plays White. Board orientation stays fixed; a live computer-owned turn runs before the next prompt. |
| `U` | Undo **one real halfmove**, restoring position, rights, en passant, clock, repetition history, claim state, move numbering and move display. Single-level only: another undo requires a new committed move. |
| `D` | Claim an available threefold-repetition or 50-move draw. |
| `DF3G1` | Announce a move with a draw claim. A legal announced move remains committed even if the claim is invalid. `D2D4` is an ordinary pawn move; `DD2D4` announces that move with a claim. |
| `1`, `2`, `3`, `4`, `5`, `6` | Select a nominal 20-, 40-, 60-, 120-, 180- or 360-second position-based search budget respectively; this does not make a move. These are estimates, not clocks or hard deadlines. |
| `S` | STOP. `RUN` starts a fresh game and resets the human assignment, undo and move display. |

After `U`, the program **waits at INPUT**, regardless of human assignment: edit the current side's move, use Enter for AUTO, or switch assignment with `X`. A committed move resumes normal assigned-color behavior. Finished games remain at INPUT for `U`, `X` or `S`; other inputs cannot restart play. An ordinary coordinate move still permits the usual reply by the assigned computer side. Enter/AUTO is the explicit single-halfmove side-switching command. No search runs while INPUT is idle. Input is not an immediate search-cancel mechanism.

[Back to the project overview](README.md).
