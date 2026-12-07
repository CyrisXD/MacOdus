#!/bin/zsh
# DOOM: The Dark Ages test setup (doom-tda branch).
#
#   scripts/doom-tda.sh install   build MageVK (CyrisXD/magevk, doom-tda-stable) and put it in the
#                                 crossover-26.3 runtime; the runtime's own MoltenVK is kept as .stock
#   scripts/doom-tda.sh play      start the app with the DOOM settings; then press Play on DOOM
#   scripts/doom-tda.sh restore   put the runtime's own MoltenVK back
#
# APP      the app to start      (default build/MacOdus.app from scripts/build-app.sh: it needs
#          the IODUS_EXE_OVERRIDE and IODUS_GAME_ARGS of this branch)
# SUPPORT  its data folder        (default ~/Library/Application Support/MacOdus; iOdus: .../iOdus)
# MAGEVK   where MageVK is built  (default ~/Library/Caches/doom-tda/magevk)
set -e
APP=${APP:-${0:A:h}/../build/MacOdus.app}
SUPPORT=${SUPPORT:-$HOME/Library/Application Support/MacOdus}
MAGEVK=${MAGEVK:-$HOME/Library/Caches/doom-tda/magevk}
LIB="$SUPPORT/Runtimes/crossover-26.3/lib/libMoltenVK.dylib"

case $1 in
install)
  [ -f "$LIB" ] || { echo "No crossover-26.3 runtime at $LIB: install it in the app first."; exit 1; }
  if [ -d "$MAGEVK/.git" ]; then git -C "$MAGEVK" fetch -q origin doom-tda-stable && git -C "$MAGEVK" checkout -q FETCH_HEAD
  else git clone -q -b doom-tda-stable https://github.com/CyrisXD/magevk "$MAGEVK"; fi
  cmake -S "$MAGEVK" -B "$MAGEVK/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" >/dev/null
  cmake --build "$MAGEVK/build" -j "$(sysctl -n hw.ncpu)" >/dev/null
  [ -f "$LIB.stock" ] || cp -p "$LIB" "$LIB.stock"
  cp "$MAGEVK/build/MoltenVK/libMoltenVK.dylib" "$LIB"
  codesign -f -s - "$LIB" 2>/dev/null
  echo "MageVK $(git -C "$MAGEVK" rev-parse --short HEAD) installed in $LIB" ;;
restore)
  [ -f "$LIB.stock" ] && mv "$LIB.stock" "$LIB" && echo "Runtime MoltenVK restored" ;;
play)
  # Settings from DOOM-TDA.md on the MageVK branch. The game is shown an AMD card.
  open -n "$APP" \
    --env MVK_CONFIG_ENABLE_EXPERIMENTAL_RAY_TRACING=1 --env MVK_CONFIG_USE_METAL_PRIVATE_API=1 \
    --env MVK_CONFIG_FAKE_SHADER_CULL_DISTANCE=1 --env MVK_CONFIG_FAKE_GEOMETRY_SHADER=1 \
    --env MVK_CONFIG_FAKE_SHADER_BUFFER_INT64_ATOMICS=1 \
    --env MAGE_MVK_ALLOW_UNSUPPORTED_FEATURES=1 --env MAGE_MVK_ENABLE_PRIVATE_SPARSE_BUFFERS=1 \
    --env MAGE_MVK_NO_SPARSE_IMAGE=1 --env MAGE_MVK_RGB9E5_BLEND=1 --env ROSETTA_ADVERTISE_AVX=1 \
    --env MAGE_MVK_SKIP_BLAS_REFITS=1 --env MAGE_MVK_RETAIN_REFS=1 --env MAGE_MVK_PRESENT_PLAIN=1 \
    --env MAGE_VK_VENDOR_ID=0x1002 --env MAGE_VK_DEVICE_ID=0x744C \
    --env "MAGE_VK_DEVICE_NAME=AMD Radeon RX 7900 XTX" --env MAGE_VK_DEVICE_TYPE=2 \
    --env MAGE_VK_DRIVER_VERSION=0x00800156 \
    --env IODUS_EXE_OVERRIDE=DOOMTheDarkAges.exe \
    --env "IODUS_GAME_ARGS=+com_skipIntroVideo 1 +com_skipKeyPressOnLoadScreens 1 ${DOOM_ARGS}"
  echo "Started $APP: choose DOOM: The Dark Ages and press Play. Benchmark: DOOM_ARGS='+RunBenchmark m2_hebeth'" ;;
*) sed -n 2,12p "$0"; exit 1 ;;
esac
