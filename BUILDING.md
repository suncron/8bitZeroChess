# Building from source

## Requirements

The supplied helpers target **Windows with Git Bash**, Python 3 and `uv` on PATH. Obtain the external tools separately.

- `pyz80==1.3.0`, invoked by `build_native.py` through `uv tool run --from pyz80==1.3.0 pyz80`.
- [zxtools](https://github.com/charlierobson/zxtools), providing `zxtools/bin-win/zxtext2p.exe` and `zxtools/bin-win/zxtool.exe` beneath the directory named by `ZX81_TEST_TOOLS`.

The assembler must already be available in the local uv cache for an offline build. Otherwise uv may retrieve it; the scripts do not bundle it. Other operating systems require compatible converter executables and corresponding path adaptations; the current helper explicitly names Windows `.exe` files.

## Build

For example, if the external zxtools checkout is `C:/work/zx-tools/zxtools`, set the environment variable to its **parent directory**, not to `zxtools` or `bin-win`:

```bash
cd src
export ZX81_TEST_TOOLS='C:/work/zx-tools'
export UV_OFFLINE=1
export PYTHONDONTWRITEBYTECODE=1
env -u PYTHONPATH python -S build_p.py
```

This rebuilds the native engine, tokenizes the BASIC frontend and inserts the native bytes into line 1 REM. The resulting P-file autostarts at line 10. Building writes generated files inside `src`; it does not replace the supplied root `MINIAZ.p`.

`src/model.inc` is the canonical fixed model: literal `DEFB` bytes only. The builder parses its 1,781-byte ZPV1 version-3 payload and verifies that the assembled model region matches it.

### Required source files

```text
src/build_p.py
src/build_native.py
src/basic_compaction.py
src/display_layout.py
src/tool_paths.py
src/platform.inc
src/reserve.asm
src/video.asm
src/core.asm
src/search.asm
src/continuation.asm
src/widening.asm
src/search_v2_params.inc
src/levels.asm
src/render.asm
src/input.asm
src/book.asm
src/model.inc
src/ui.bas
src/level_config.json
```

`display_layout.py` compacts only trailing blank display cells into a 428-byte D_FILE, retaining 24 visual rows and both 32-cell bottom INPUT rows. The generated frontend wrapper adds command 11 for the combined computer turn (book/manual-seed query, real-clock search and commit) at BASIC line 610; commands 0–10 remain available.

`build_native.py` generates `engine.asm`, assembling those native includes at origin 16514. `input.asm`, `book.asm` and the supplied `level_config.json` are required for this release. The configuration records Timer-V2 FRAMES ticks, six lower-level real-clock targets, CMD6 manual seeds, actual-B6 high-level simulation multipliers and the 65,535-simulation ceiling. It contains deployment settings, not training software; old root-cost numerators are not runtime timing authority. No other Python packages are imported by the build helpers themselves; pyz80 runs separately through uv.

Generated outputs include `engine.asm`, `engine.bin`, `engine.map`, `engine.lst`, `engine.labels.json`, `native-build.json`, `MINIAZ.bas`, `MINIAZ.p`, `p-build.json` and the temporary insertion file `temp.q`. `MINIAZ.bas` contains a REM placeholder: tokenizing it alone is **not** a substitute for the complete build.

## Deployment model

The package supplies a fixed 1,781-byte integer policy/value model in `src/model.inc`. Rebuilding uses those exact bytes; no model-generation step or machine-learning framework is required. `RELEASE.json` records its format, payload hash and final program identities.

## Check the result

From `src`, compare the rebuilt image with the supplied root image:

```bash
sha256sum MINIAZ.p ../MINIAZ.p
cmp MINIAZ.p ../MINIAZ.p
```

Identical files must produce identical hashes, and `cmp` must exit successfully without output. `p-build.json` records the generated P-file hash, byte count and parsed model-payload hash; `native-build.json` records the native hash, addresses and source bindings. The expected model-payload hash is recorded in `RELEASE.json`; it is distinct from the hash of the textual include.

`RELEASE.json` records the supplied program, native image, model and cassette-audio identities. Model head 132 and API byte 21 use a White-relative value; the search converts fresh Black evaluations to the side-to-move perspective.
The 149 heads comprise the existing from/to/promotion policy factors, White-relative value at head 132 and 16 direction terms at heads 133–148. Outputs 0–132 remain at `0x6D00`; directions are stored separately at `0x6FF0`; hidden activations remain at `0x6D85`. The V3 compression stores 83 LUT bytes and reconstructs the remaining 173 entries as ones. The same complete rules, UI, tactical continuation, progressive widening and Timer-V2 controller accompany the fixed model.

## Engine internals

These details are for readers working on the Z80 sources.

- Integer neural network with 784 inputs, 4 hidden units and 149 outputs.
- Fixed ZPV1 version-3 deployment model occupying 1,781 bytes, with ternary input weights and an 83-byte stored exponential LUT followed by 173 implicit ones.
- Factorized from/to/promotion policy plus 16 learned direction terms (heads 133–148); head 132 is the White-relative value.
- Compact geometric direction classification: direct ray recognition and a bounded four-entry knight lookup, without an additional mutable buffer.
- Exact signed output products use an odd-term split and doubled coefficients, without a multiplication table or extra mutable workspace.
- Native output storage preserves heads 0–132 at `0x6D00`, adds direction heads at `0x6FF0`, and keeps four hidden activations at `0x6D85`.
- Sparse board features and NNUE-inspired incremental accumulator updates.
- PUCT search with a 256-node tree, 16 bytes per node, a depth cap of 15 plies and a simulation cap of 65,535 per search.
- Progressive widening of policy-ranked legal moves at nonroot nodes not in check: `min(legal_count, 2 + floor(node_visits / 4))`. Root and checked nodes eagerly admit the complete legal list when capacity permits. Priors use the complete legal-list denominator; incomplete-child coverage stays explicit.
- Bounded branching neural tactical continuation outside the persistent tree at capacity-blocked leaves: captures, en passant, all promotions and legal check evasions. A shared allowance of eight additional descents bounds each continuation within the 15-ply total limit.
- Terminal mate propagation and repetition detection within the search.
- Small randomized opening book with direct replies.
- Piece-specific step/ray move generation and target-centric attack detection on a compact 0x88 board.

Tactical continuations use the neural value, with no static stand-pat while in check. Resource cutoffs remain estimates, not mate proofs. Incremental admission and bounded continuations increase available search coverage without claiming that every important variation is finished. One simulation may evaluate several positions.

### Turn timing and native commands

Nine levels control real search work. Levels 1–6 have nominal whole-turn targets of **20, 40, 60, 120, 180 and 360 seconds**. On a normal computer turn (command 11), a book miss starts a real ROM FRAMES low-15-bit clock. The deadline is checked only after a complete simulation backup, never halfway through a simulation. Book replies remain immediate.

Levels 7–9 first perform the same 360-second level-6 prefix for the same position, capture its actual completed simulation count **B6**, then continue the **same initialized tree** to 2×, 4× or 8× B6, capped at 65,535 simulations. These are completed-simulation multipliers, not thinking-time multipliers. The same 256-node tree, 15-ply depth bound and neural evaluator apply at every level.

Manual native command 3 retains explicit fixed-count operation. Command 6 returns only manual seeds 32/64/96/192/288/576 (higher levels 1152/2304/4608); these query values are neither the timed turn's completed count nor actual B6.
