# MiniAZ r8

The bounded tactical probe confirms checkmate by playing a legal checking reply and testing the resulting position. Search backs up confirmed results and avoids selecting a known immediate loss when another resident root move has not been proven lost. The fixed model, level targets and higher-level multipliers are unchanged.

## Verification scope

- On the tested panel of eight immediate-mate threat positions, the number of moves allowing avoidable mate on the next reply fell from 6/8 to 0/8 at each matched cap of 200 million and 500 million Z80 T-states. The earlier slips covered seven distinct positions across the two caps. The panel's own-mate, unavoidable-loss and quiet controls retained their choices. The verification covered 28 legal commits and 14 parity controls. This is a targeted comparison, not a general playing-strength result.
- Original PAL ZX81 ROM tests in a headless setup covered boot, real keyboard input and timed replies to `A2A3` at levels 1 and 3. Both turns retained at least 106 bytes between the active stacks in the audited execution. Level 3 filled the search tree and explored newly linked children after saturation. Keyboard checks included invalid input, Undo, side switching, a single automatic halfmove, ponder interruption and STOP/RUN.
- The archive's build inputs reproduce the exact P-file, native payload, labels and embedded deployment model. Physical ZX81 hardware and a full sweep of playing times were not validated.
