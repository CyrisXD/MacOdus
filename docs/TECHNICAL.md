# MacOdus technical notes

How MacOdus is built and how it works inside. For what it is and how to use it, see the [README](../README.md).

## Build from source

You need Xcode (Swift 6 tools) and the backend. The backend and the runtime DLLs
are separate builds.

```sh
# 1. The backend (see the README of the backend repository)
git clone -b macodus https://github.com/CyrisXD/MacOdus-backend.git ~/projects/MacOdus-backend
cd ~/projects/MacOdus-backend
cargo build --locked --release -p xodus-cli -p xodus-service

# 2. The Xbox runtime DLLs (Xodus Wine 11 tree + Nexus and MacOdus patches; long build)
cd ~/projects/MacOdus
scripts/build-runtime.sh ~/projects/macodus-runtime-build

# 3. Sign the backend: a Developer ID identity if the keychain has one, else
#    the local "MacOdus Local Signing" identity (keeps the Keychain access)
#    (else ad-hoc, which asks for Keychain access after each build). Make the
#    local identity once (self-signed; codesign does not need it trusted):
#      openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -keyout k.pem -out c.pem \
#        -subj "/CN=MacOdus Local Signing" -addext "extendedKeyUsage=critical,codeSigning"
#      openssl pkcs12 -export -legacy -inkey k.pem -in c.pem -out id.p12 -passout pass:x
#      security import id.p12 -P x -T /usr/bin/codesign && rm k.pem id.p12
scripts/sign-backend.sh

# 4. Run from source, or build the app bundle
swift build
.build/debug/iOdus --windowed
scripts/build-app.sh            # makes build/MacOdus.app
```

MacOdus finds `xodus-cli` in this order: `$IODUS_XODUS_CLI`, the app bundle, then
`~/projects/MacOdus-backend/target/release/xodus-cli`.

### Scripts

| Script | What it does |
|---|---|
| `scripts/build-app.sh [--notarize] [version]` | Builds `build/MacOdus.app` with the backend, the runtime DLLs, and the icon. Signs it with the hardened runtime. With `--notarize`, Apple notarizes it (notary profile `iodus-notary`) and the ticket is stapled. |
| `scripts/make-dmg.sh [--notarize]` | Makes `build/MacOdus-<version>.dmg` from `build/MacOdus.app`: the app, an Applications link, and a background (`scripts/dmg/background.swift`). Signs it, and with `--notarize`, notarizes and staples it. Uses only macOS tools. |
| `scripts/build-runtime.sh <work folder>` | Builds `xgameruntime.dll` and the other Xbox runtime DLLs from the pinned Xodus Wine source, the patches in `scripts/nexus-runtime-patches/` (from Xodus Nexus) and `scripts/runtime-patches/`. Also builds the proxies in `scripts/runtime-compat/`. Needs no other checkout. |
| `scripts/build-wine-runtime.sh [<work folder>]` | Builds the Wine 11 runtime ("CrossOver 26.3 Wine") from the pinned CrossOver source. Stages: `source`, `deps`, `wine`, `assemble`, `d3dmetal`, `package`. |
| `scripts/sign-backend.sh` | Signs `xodus-cli` and `xodus-service` with the same identity and entitlements as the app. |
| `scripts/iodus-wine` | Runs Wine with the MacOdus prefix, for manual tests. |
| `scripts/xodus-bridge.py` | A TCP bridge to the service socket, for manual tests. |

## How MacOdus works

```
MacOdus (SwiftUI)
  ├─ xodus-cli (subprocess)      account, library, Store packages, downloads,
  │                              achievements, friends, messages
  ├─ xodus-cli service           the account service on a Unix socket
  │    └─ XodusBridge (TCP)      Wine programs cannot use Unix sockets
  └─ xodus-cli run … <wine>      decrypts the game executable and starts the game
       └─ Wine + D3DMetal        with the Xbox runtime DLLs in the prefix
```

- MacOdus starts `xodus-cli` as a subprocess. It does not link the Rust code.
  The account tokens stay in the backend and in the Keychain.
- **Library:** `xodus-cli library --json` gives the entitlements. The public Store
  catalog gives the titles and the art. The title history of the account gives
  the last played games and the gamerscore.
- **Downloads:** `xodus-cli streaming` downloads a game with progress lines on
  stdout and takes pause and resume on stdin. One download runs at a time.
- **Play:**
  1. MacOdus prepares the prefix of the game's runtime, if necessary.
  2. MacOdus starts `xodus-cli service`, if it is not running.
  3. MacOdus reads the executable from `MicrosoftGame.config`, and runs
     `xodus-cli run <folder> <wine> --exe <exe> --materialize-chain --market <region>`.
- **Stop:** MacOdus closes the game windows first (`taskkill` without `/f`). If the
  game is still open after 10 seconds, MacOdus interrupts it.
- **Unity games:** D3DMetal crashes on Cmd+Tab in exclusive full screen. MacOdus
  starts Unity games with `-window-mode borderless`.

## Game runtimes

A runtime is a Wine build with D3DMetal. Each runtime has its own Wine prefix,
because two Wine versions must not share one.

| Runtime | Wine | Where it comes from |
|---|---|---|
| Game Porting Toolkit 3.0 (default) | 7.7 | The Gcenx build of Apple's toolkit, downloaded in the setup |
| CrossOver 26.3 Wine | 11.0 | Built by `scripts/build-wine-runtime.sh` from the CrossOver 26.3 source; Settings > Game runtimes offers the download |
| CrossOver 26.3 Wine + D3DMetal 4 (beta) | 11.0 | The same Wine, with D3DMetal 4 from Game Porting Toolkit 4; macOS 26 or later (its Metal 4 backend needs macOS 27); Settings > Game runtimes offers the download |
| Highball arm64 engine | 11.18 | Native arm64 Wine with FEX, from Highball; macOS 27 or later, and only in an app with the signed Wine loader |
| iOdus patched (alpha) | 11.18 | The Highball engine with one more fix (patch 0058); same requirements |

The runtime downloads come from the [iOdus releases](https://github.com/burghr/iOdus/releases);
MacOdus checks the SHA-256 of each file before it installs it.

- **Settings > Game runtime:** A sets the default runtime. X prepares the prefix
  of a runtime again. A runtime that is not installed shows **Download**.
- **Game page > Runtime:** sets the runtime of one game. MacOdus does not allow the
  change while a save of the game is not uploaded, or while it has a save conflict.
- **D3DMetal** is Apple's binary, and the runtime package does not contain it.
  MacOdus copies D3DMetal 3 from the Game Porting Toolkit that you installed. The
  beta runtime downloads D3DMetal 4 as a separate package (see below).
- **Visual C++ runtime:** Settings > Microsoft Visual C++ runtime installs
  Microsoft's runtime into all runtime prefixes. A new prefix gets it at its setup.
- **Compatibility parts for Wine 7.7** (in `scripts/runtime-compat/`):
  - a `d3d11.dll` proxy, because D3DMetal answers E_INVALIDARG for some multisample counts
  - a `winhttp.dll` proxy, because the GPTK WinHTTP has no `WINHTTP_OPTION_URL`, and
    GDK games need it for their Xbox Live requests
  - a forwarder for the app notification API set
- The plan and the build notes are in [`docs/runtime-versions-plan.md`](runtime-versions-plan.md).

### D3DMetal 4 and Forza Horizon 6

Forza Horizon 6 needs DirectX 12 enhanced barriers, which only D3DMetal 4 has.
D3DMetal 4 is part of Apple's Game Porting Toolkit 4 beta. MacOdus offers it on
macOS 26 or later; it turns off D3DMetal's Metal 4 backend below macOS 27.

- **Install:** Settings > Runtimes > Game runtime > "CrossOver 26.3 Wine +
  D3DMetal 4 (beta)". MacOdus downloads the Wine package and the D3DMetal package
  from the iOdus release, checks both SHA-256 values and Apple's signature, and
  installs the runtime. The Forza Horizon 6 game page says when the runtime is
  missing, and the game uses the beta runtime when it is installed.
- **The D3DMetal package** (`d3dmetal-4.0b3.tar.xz`) is the `redist` folder of
  Apple's toolkit, unchanged, with Apple's license, acknowledgements, and
  read-me files. `scripts/package-d3dmetal.sh` makes it. Apple's license allows
  its free, non-commercial distribution (sections 2A(iii) and 2C).
- **For development:** `scripts/make-d3dmetal4-runtime.sh` makes the same
  runtime from a local Wine build and a local `redist` folder.

The D3DMetal 4 runtime also has a `d3d12.dll` layer from Highball in front of
D3DMetal (`scripts/runtime-compat/highball-d3d12-shim.c`). For Forza Horizon 6,
MacOdus also:

- reports an Intel GPU to D3DMetal (`GameCompat.swift`);
- writes a Gaming Services version (38.117.27001.0) into the registry of each
  prefix, because the game checks it;
- puts the PlayFab save proxy from Xodus Nexus in front of the game's
  `PlayFabGameSave.dll` in the temporary launch folder
  (`scripts/runtime-compat/iodus-wine-launch`); without it, the game stops with
  E:0-17-4.

Reported by other projects: short freezes about every 1.3 seconds during play,
caused by the game's copy protection under Rosetta.

## Saves

The Xbox runtime keeps the cloud saves of a game in the prefix of its runtime:
`drive_c/users/<user>/AppData/Local/XodusGameSave/<xuid>/<scid>/`.

- **Status:** The game page shows "Cloud saves synced", "not uploaded yet",
  "Uploading the save…", or "Save conflict".
- **Upload at quit:** Many games write the save when they quit, and then end at
  once. After a game ends with a save that is not uploaded, MacOdus runs a short
  sync step with the same runtime (`rundll32 xgameruntime.dll,XodusSyncSaves`).
  The step sets no Xbox presence.
- **Conflict:** When the Mac save and the cloud save both changed, Play asks which
  save to keep: "Use cloud save" or "Keep Mac save". MacOdus backs up the Mac save
  before it downloads the cloud save.
- **Save backups:** The game page lists the backups. A restores a backup (after a
  new backup of the current save), and X deletes one.

## Achievements

- The `winhttp.dll` proxy writes a signal line when a game sends an achievement
  unlock. MacOdus then reads the achievement list from Xbox Live. Only an
  achievement that Xbox Live lists as unlocked gets a popup, so the popup also
  confirms that Microsoft has the unlock.
- While a game runs, MacOdus also reads the list every 5 minutes, and one time when
  the game stops.
- The popup shows at the bottom center of the screen, above the game, for 6 seconds.
  Each unlock also goes into the notification list.
- Games that use event-based achievements: the runtime keeps their events in a
  local file, but does not upload them yet.

## Friends, messages, and Store

- **Social:** one page with two tabs (LB and RB). Friends shows online friends
  first, then favorites. A opens a profile card. Messages shows the Xbox inbox;
  A opens a conversation, and you can write and send messages.
- **Store:** public lists without sign-in. The last tile of a Game Pass row,
  **See all**, opens every game of the list in a grid. There, Y filters the
  games by name and X sorts them A to Z. A game in your library opens its game
  page. Other games open a Store page with the description, genres, release
  year, age rating, user rating, and features, and a strip with the trailer and
  the screenshots. A on the trailer plays it, and A on a screenshot shows it
  full screen; left and right change the picture, and B closes it. The page
  links to xbox.com, because MacOdus cannot buy games.
  A game page shows the same facts, description, and strip; down moves to
  the strip.

## Cloud streaming

- Games in the Xbox Cloud Gaming list show **Stream** on their game page. When the
  cloud list has an edition of the game (for example "Standard Edition"), MacOdus
  finds that edition through the Store data.
- MacOdus opens the official web player in a web view, and covers it with its own
  screens: loading, the queue, and errors. You sign in on Microsoft's real page.
- Hold B, or press Shift+Esc, for the stream menu: resume, show the page, or stop.
- The guide of the web player works. Voice chat is off, because MacOdus has no
  microphone access.

## Files and folders

| Path | Content |
|---|---|
| `~/Games/MacOdus/<title>` | Installed games (Settings can change the folder for new installs) |
| `~/Library/Application Support/MacOdus/state.json` | The download queue and the installed games |
| `~/Library/Application Support/MacOdus/Runtime/` | The GPTK runtime and, for development builds, the runtime DLLs |
| `~/Library/Application Support/MacOdus/Prefix/` | The Wine prefix of the GPTK runtime |
| `~/Library/Application Support/MacOdus/Runtimes/<id>/` | More runtimes, each with a `runtime.json` |
| `~/Library/Application Support/MacOdus/Prefixes/<id>/` | The Wine prefixes of more runtimes |
| `~/Library/Application Support/MacOdus/SaveBackups/` | Save backups |
| `~/Library/Application Support/MacOdus/notifications.json` | The last 50 notifications |
| `~/Library/Logs/MacOdus/` | One log for each game, and `Stream.log` |
| `~/Library/Caches/MacOdus/` | Store images |

**Log export:** Settings > Export logs makes a zip file on the Desktop. MacOdus
removes tokens, email addresses, XUIDs, your account name, your user name, and
your home folder from it.

## Development

```sh
swift test                                   # all unit tests (no network, no Wine)
.build/debug/iOdus --demo --windowed         # sample games, no account
.build/debug/iOdus --snapshot out.png home   # one frame of a screen to a PNG file
```

The snapshots use sample games, not your account. Snapshot screens include `home`, `library`, `detail`, `install`, `downloads`,
`settings`, `friends`, `messages`, `conversation`, `achievements`, `hub`, `store`, `storeall`,
`runtimes`, `runtimesgame`, `savebackups`, `achievementpopup`, and the setup and
stream screens.

### Environment variables

| Variable | Use |
|---|---|
| `IODUS_XODUS_CLI` | The path of `xodus-cli` |
| `IODUS_WINEDEBUG` | Wine debug channels for games, for example `+loaddll,err+all,trace+gdkc` |
| `IODUS_ROSETTA_AVX=0` | Do not report AVX to games (MacOdus sets `ROSETTA_ADVERTISE_AVX=1`) |
| `IODUS_PRESENCE=0` | No Xbox title presence from the runtime |
| `IODUS_LIVE=1` | Run the tests that read real data (setup download, save status) |
| `IODUS_NETWORK_TESTS=1` | Also test the public Store catalog |
| `IODUS_RUNTIME_PACKAGE=<file>` | Test the install of a runtime package |

Tests never use the real folders in `~/Library/Application Support/MacOdus`, and
demo mode never reads the real runtime folders.

## Project rules

See [`CONTRIBUTING.md`](../CONTRIBUTING.md). The most important rule: **Xbox Live
gets real data only.** Code and tests never send made-up or test data (events,
achievements, presence, saves, messages, friend or Store actions) to Xbox Live or
other Microsoft services. Reads are allowed. Tests of code that writes use a fake
server or injected answers.
