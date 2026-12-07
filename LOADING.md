# Loading on a Sinclair ZX81

Target: Sinclair ZX81 with a 16 KiB RAM expansion.

1. Connect the audio output of a computer or audio player to the ZX81's EAR input using a suitable cassette/audio cable.
2. On the ZX81 enter `LOAD ""` and press NEW LINE.
3. Play `MINIAZ.wav` at normal speed. Do not apply sound effects or time stretching. Adjust playback volume if the ZX81 does not load reliably.
4. Allow the complete recording to finish. The program is configured to start automatically after loading.

The WAV contains cassette data, not music. Its decoded data reproduces the complete standard-ROM SAVE area of the accompanying `MINIAZ.p`; the P-file also contains an editor newline outside that saved area. Software decoding checks do not establish loading reliability on physical hardware; a physical ZX81/audio-path test has not been performed.
