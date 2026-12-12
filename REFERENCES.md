# References

- Silver et al., *AlphaZero* (2017): policy and value guidance for Monte Carlo tree search.[1] This is an idea reference, not a description of MiniAZ's deployed weights.
- DeepMind's `mctx`, pinned revision: root Gumbel candidate selection and sequential halving.[2] MiniAZ retains its own bounded schedule and non-root PUCT.
- FIDE *Laws of Chess*: rule reference for move legality and game endings.[3]
- *ZX81 BASIC Programming*, chapter 28: ZX81 system variables.[4]
- Charlie Robson's `zxtools`: BASIC conversion, native REM insertion and autostart.[5]
- `pyz80` 1.3.0: Z80 cross-assembler.[6]
- Simon Holdsworth's *ZX81 Tape Utilities*: P-file to cassette audio conversion.[7]

The exact bounded mate probe described in [BUILDING.md](BUILDING.md) is MiniAZ's implementation.

## Sources

[1] https://arxiv.org/abs/1712.01815
[2] https://github.com/google-deepmind/mctx/blob/428bfb7e1c931715cd3d74f9c65e9991afd86df8/mctx/_src/policies.py
[3] https://handbook.fide.com/chapter/E012023
[4] https://worldofspectrum.net/ZX81BasicProgramming/chap28.html
[5] https://github.com/charlierobson/zxtools/tree/1880692667e80681a7773d65fe34009bed21ef5b
[6] https://pypi.org/project/pyz80/1.3.0
[7] https://zx81stuff.org.uk/zx81/tapeutils/overview.html
