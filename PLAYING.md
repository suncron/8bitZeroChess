# Playing ZX81 Mini-AZ

The deployment weights are a host policy/value self-play continuation of the original Stockfish-guided, quantization-aware teacher-distilled model and its material-focused refinement, not a pure self-play-from-scratch AlphaZero model. In a finite native comparison against the initial model, the selected MID model scored 2 wins, 5 draws and 1 loss, while LAST scored 1 win, 4 draws and 3 losses, over eight completed games each at 128 simulations with book and noise disabled and four color-swapped starts. These results do not establish Elo or general strength superiority. The known Black tactical counterexample remains. The selected deployment generation is s1-u8584-1796798769603772600 at optimizer step 8584. The completed production run retained 15804 optimizer updates, 5097 completed games and 906226 recorded moves. Initial, selected and last model identities are recorded separately in RELEASE.json. Host self-play training does not establish native-search parity or improved playing strength.

For loading instructions, see [LOADING.md](LOADING.md).

The fixed-orientation 8×8 letter board has White at the bottom, file/rank coordinates, normal White pieces and inverse-video Black pieces. Current side and human assignment appear above the last three numbered fullmove rows. White and Black moves occupy fixed columns. The display retains up to six real halfmoves; after White moves, the current row has an empty Black column. Promotion suffixes are retained. Enter moves as shown below.

Enter uppercase commands without spaces, then press NEW LINE:

| Input | Action |
|---|---|
| `E2E4` | Play a coordinate move. Castling uses king coordinates: `E1G1`, `E1C1`, or the corresponding Black move. |
| `E7E8N` | Promotion: append `N`, `B`, `R` or `Q`; an omitted suffix defaults to queen. |
| Empty input or `AUTO` | Play exactly one computer halfmove for the current side, then assign the human the new side-to-move and wait at INPUT. The board does not rotate. There is no second automatic reply. |
| `X` | Switch the assigned human color. The human initially plays White. Board orientation stays fixed; a live computer-owned turn runs before the next prompt. |
| `U` | Undo **one real halfmove**, restoring position, rights, en passant, clock, repetition history, claim state, move numbering and move display. Single-level only: another undo requires a new committed move. |
| `D` | Claim an available threefold-repetition or 50-move draw. |
| `DF3G1` | Announce a move with a draw claim. A legal announced move remains committed even if the claim is invalid. `D2D4` is an ordinary pawn move; `DD2D4` announces that move with a claim. |
| `1`, `2`, `3`, `4`, `5`, `6` | Select a nominal 20-, 40-, 60-, 120-, 180- or 360-second real-clock search target respectively; this does not make a move. |
| `7`, `8`, `9` | Select respectively 2×, 4× or 8× the actual completed simulation count B6 captured after the same position’s 360-second level-6 prefix, continuing the same initialized tree, capped at 65,535 simulations. Selecting a level does not make a move. Opening-book replies remain immediate at all nine levels. |
| `S` | STOP. `RUN` starts a fresh game and resets the human assignment, undo and move display. |

After `U`, the program **waits at INPUT**, regardless of human assignment: edit the current side's move, use NEW LINE for AUTO, or switch assignment with `X`. A committed move resumes normal assigned-color behavior. Finished games remain at INPUT for `U`, `X` or `S`; other inputs cannot restart play. An ordinary coordinate move still permits the usual reply by the assigned computer side. NEW LINE/AUTO is the explicit single-halfmove side-switching command. No search runs while INPUT is idle. Input is not an immediate search-cancel mechanism.

## Search statistics

`SIM` shows the simulations actually completed by the last real search, not its requested budget or the number of neural-network evaluations. `DEPTH` is that search's maximum reached ply (halfmove), including tactical continuations, not an exhaustive minimax depth or a strength rating. A simulation may perform multiple neural evaluations in a tactical continuation; cached and terminal work can also complete simulations without a new neural evaluation.

A fresh game, a human-only move or an immediate opening-book reply shows `SIM 0 DEPTH 0`. Invalid input, a level change and idle INPUT retain the last real result. Undo clears both values to zero. Values remain visible after a completed search; they are not a live progress counter.

[Back to the project overview](README.md).