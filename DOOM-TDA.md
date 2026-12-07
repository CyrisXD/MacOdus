# DOOM: The Dark Ages test branch

This branch runs DOOM: The Dark Ages (Game Pass) on the crossover-26.3 runtime with
[MageVK](https://github.com/CyrisXD/magevk/tree/doom-tda-stable), a MoltenVK fork that uses
Metal's hardware ray tracing. About 8 to 10 fps on an M5 Max; the CPU encoding Metal commands
under Rosetta is the limit.

1. Build the app from this branch: `scripts/build-app.sh` (gives `build/MacOdus.app`).
2. Install the crossover-26.3 runtime and DOOM: The Dark Ages in the app.
3. `scripts/doom-tda.sh install` builds MageVK and puts it in the runtime (needs cmake and Xcode).
   The runtime's own MoltenVK is kept; `scripts/doom-tda.sh restore` puts it back.
4. Quit the app, then `scripts/doom-tda.sh play`, choose DOOM and press Play.
   For the built-in benchmark: `DOOM_ARGS='+RunBenchmark m2_hebeth' scripts/doom-tda.sh play`.

What this branch adds to the app: `IODUS_EXE_OVERRIDE` (the script starts `DOOMTheDarkAges.exe`
directly instead of `idTechLauncher.exe`) and `IODUS_GAME_ARGS` (extra game arguments). The
MageVK settings are environment variables in `scripts/doom-tda.sh`; each one is explained in
`DOOM-TDA.md` on the MageVK branch.

Not tested: other Macs than an M5 Max, and the FEX runtimes (the MageVK build has an arm64 slice,
but `doom-tda.sh` only installs into crossover-26.3).
