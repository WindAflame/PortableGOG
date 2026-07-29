# Architecture

## How it works

Unlike Sonic 3 A.I.R., Ring Racers needs no copyrighted ROM and no
`%APPDATA%` redirection: it already writes its save data (`ringdata.dat`,
`ringprofiles.prf`, `ringconfig.cfg`) next to its own executable. That's
naturally portable already, so the launcher `.ini` has no
`[FilesMove]`/`[DirectoriesMove]`/`[DirectoriesCleanupIfEmpty]` sections at
all — just `[Launch]` + `[Activate]`. See [Save data](#save-data) below for
the one caveat this creates for `.paf.exe` upgrades.

The official Windows release is not a plain ZIP. It's a self-extracting
**WinRAR (RAR5) archive** (`Dr.Robotnik.s-Ring-Racers-<version>-Installer.exe`)
that normally shows an SFX install wizard when double-clicked on Windows, but
can be read directly as an archive — no need to run it or have Windows.
`unzip`/`7z` both fail on it silently (most files come out 0 bytes, only a
couple happen to use a compression method they support); `unrar` reads it
correctly. See [Fetching the game](#fetching-the-game) below.

## Project structure

```text
.
├── build.sh                 # Orchestrator (fetch + icon + package + launcher)
├── .env.example             # Build configuration template
├── src/
│   ├── scripts/
│   │   ├── config.sh        # Shared variables (loaded by other scripts)
│   │   ├── fetch.sh         # Download template + Ring Racers, extract with unrar
│   │   ├── icon.sh          # Generate app icons from ICON_PATH (optional)
│   │   ├── launcher.sh      # Locate/download the Launcher Generator + print manual icon step (optional)
│   │   ├── package.sh       # Assemble the package
│   │   ├── zip.sh           # Create a distributable ZIP (--zip)
│   │   ├── paf.sh           # Create a .paf.exe installer (--paf, Windows only)
│   │   └── setup.sh         # Check and install required system packages
│   └── template/            # Package source files (override the PA.c template)
│       ├── App/AppInfo/
│       │   ├── appinfo.ini      # Package metadata
│       │   ├── installer.ini    # Installer config (documents the save-data caveat)
│       │   └── Launcher/
│       │       └── RingRacersPortable.ini  # Launcher config — just [Launch]+[Activate]
│       ├── Other/Source/
│       │   ├── RingRacersPortable.ini      # User config template
│       │   └── Readme.txt                  # End-user documentation
│       └── help.html            # Help page
├── docs/
│   └── architecture.md      # This file
├── resources/               # Downloaded automatically
│   ├── RingRacers/          # Extracted game files
│   ├── RingRacers_Installer_<version>.exe  # Cached download (RAR5 archive)
│   ├── icon_generated/      # Generated icons (from ICON_PATH, if set)
│   ├── PortableApps.comInstaller/    # Cached Installer tool (from paf.sh)
│   ├── PortableApps.comLauncher/     # Cached Launcher Generator (from launcher.sh)
│   └── PortableApps.com_Application_Template_3.9.0/
├── build/                   # Build output (generated)
│   └── RingRacersPortable/  # Ready-to-use portable package
└── dist/                    # --zip / --paf output (generated)
    ├── RingRacersPortable_<version>.zip
    └── RingRacersPortable_<version>.paf.exe
```

## Scripts

| Script                     | Role                                                              |
| -------------------------- | ----------------------------------------------------------------- |
| `build.sh`                      | Orchestrator — runs fetch, icon, package, then launcher               |
| `src/scripts/setup.sh`          | Checks and installs required system packages                         |
| `src/scripts/config.sh`         | Shared configuration — loads `.env`, defines all paths and URLs      |
| `src/scripts/fetch.sh`          | Downloads template + Ring Racers installer if missing, extracts with `unrar` |
| `src/scripts/icon.sh`           | Generates app icons from `ICON_PATH` if set (no-op otherwise)        |
| `src/scripts/package.sh`        | Assembles the package from `resources/` and `src/template/` into `build/` |
| `src/scripts/launcher.sh`       | If `ICON_PATH` is set, locates/downloads the Launcher Generator and prints the manual step to embed the icon in the exe |
| `src/scripts/zip.sh`            | Zips `build/RingRacersPortable/` into `dist/` (run via `build.sh --zip` or standalone) |
| `src/scripts/paf.sh`            | Runs the PortableApps.com Installer against `build/RingRacersPortable/` to produce a `.paf.exe` in `dist/` (Windows only; run via `build.sh --paf` or standalone) |

`config.sh` is sourced (not executed) by the other scripts. All variables are defined there.

`icon.sh`, `launcher.sh`, `paf.sh`, and `setup.sh`'s core logic are shared
verbatim with the [sonic3air](https://github.com/WindAflame/PortableGOG/tree/sonic3air)
branch's build system — they're fully game-agnostic (driven entirely by
`config.sh`). Only `fetch.sh` and `package.sh` are Ring Racers-specific.

`.env` is loaded by `config.sh` via `source <(grep ... | tr -d '\r')` — plain
bash sourcing, not a `.env` parser. Any value with a backslash or a space
(Windows paths) **must** be wrapped in double quotes, or bash silently mangles
it: unquoted backslashes get stripped (`C:\Users\me` → `CUsersme`), and an
unquoted space splits the value into extra words, which can crash `set -e`
scripts entirely (a bare `-` in a path segment gets interpreted as a command).

## Fetching the game

`fetch.sh` downloads `Dr.Robotnik.s-Ring-Racers-<GAME_VERSION>-Installer.exe`
from the [GitHub releases page](https://github.com/KartKrewDev/RingRacers/releases)
and extracts it with `unrar x` into `resources/RingRacers/`. This is safe —
`unrar` only reads the archive, it never executes the installer or writes
anywhere outside the target folder.

Excluded from the portable package by `package.sh`'s rsync (`--exclude`):

- `kartmaker/` — a bundled dev tool for building custom sprites/mods, not needed to play
- `HVRBuilder-v3.1-Setup-(64-bit).exe` — a separate Windows installer bundled alongside the game (likely a video codec for cutscenes); excluded pending confirmation it's actually required to play

If cutscenes fail to play in the built package, try running
`resources/RingRacers/HVRBuilder-v3.1-Setup-(64-bit).exe` manually once, or
re-include it in `package.sh`'s rsync call.

## Icon

Set `ICON_PATH` in `.env` to a local PNG/ICO file or a URL.

1. `src/scripts/icon.sh` downloads it if needed, then uses ImageMagick to
   generate `appicon_16/32/75/128.png` and a multi-resolution `appicon.ico`
   into `resources/icon_generated/`.
2. `package.sh` copies these into `build/RingRacersPortable/App/AppInfo/`
   instead of the template placeholders when present. This alone updates the
   icon shown in the help page, the PA.c Platform app listing, and the
   `.paf.exe` installer.
3. `src/scripts/launcher.sh` locates (or downloads) the **PortableApps.com
   Launcher Generator** and prints a manual step — it does **not** run the
   Generator itself. The Generator is a Windows wizard with no silent/CLI
   mode, so this can't be scripted.

**Manual step (required to change the exe's own file icon):** drag
`build/RingRacersPortable/` onto `PortableApps.comLauncherGenerator.exe` (path
printed by `launcher.sh`, or set explicitly via `PA_LAUNCHER_PATH`) and follow
the wizard. It reads `App/AppInfo/Launcher/*.ini` + `App/AppInfo/appicon.ico`
from the app directory and recompiles `RingRacersPortable.exe`, embedding the
icon as the exe's own PE resource — this is what Windows Explorer displays,
and it can only be set at compile time, not by swapping the `.ico` file
alongside it. Skipping this step leaves the exe with the template's default
icon even though `App/AppInfo/appicon*` were updated.

If `ICON_PATH` is unset or ImageMagick isn't installed, the build falls back
to the template's default icons and `launcher.sh` is a no-op.

## Save data

Ring Racers writes `ringdata.dat`, `ringprofiles.prf`, and `ringconfig.cfg`
directly next to `ringracers.exe`, inside `App/RingRacers/`. That's why no
launcher `[DirectoriesMove]` is needed for local use — `bash build.sh`
re-runs `rsync -a` (no `--delete`), which overlays new game files without
touching existing saves in an already-built `build/RingRacersPortable/`.

**Caveat:** installing a newer `.paf.exe` over an existing install replaces
`App/` wholesale (that's the whole point of the PA.c Format's Data/App split
— App/ is meant to be disposable). Since Ring Racers' saves live inside
`App/RingRacers/` rather than `Data/`, a `.paf.exe` upgrade would wipe them.
Back up the three files above before upgrading that way, or just keep
re-running `build.sh` in place instead of reinstalling via `.paf.exe`.

## Customization

- **User config**: Copy `Other/Source/RingRacersPortable.ini` next to `RingRacersPortable.exe` to override launcher settings (splash screen, run locally, etc.).

## Testing

1. Run `build/RingRacersPortable/RingRacersPortable.exe` on Windows
2. Verify the game launches straight into the main menu (no missing-data errors)
3. Play briefly, save/change a setting, close the game
4. Verify `App/RingRacers/ringconfig.cfg` reflects the change

### Icon (if `ICON_PATH` is set)

1. Inspect `resources/icon_generated/appicon.ico` and `appicon_*.png` — each
   should be a single file per size (a multi-frame `.ico`/`.png` source that
   got split into `appicon_16-0.png`, `-1.png`, ... means `icon.sh` didn't
   pick a single frame correctly)
2. Extract a couple of frames to check they're sharp, not blurry/upscaled:
   `convert build/RingRacersPortable/App/AppInfo/appicon.ico[4] /tmp/check.png`
3. Verify `build/RingRacersPortable/App/AppInfo/appicon*` match the generated
   ones (help page / PA.c Platform listing / `.paf.exe` icon)
4. After running the manual `launcher.sh` step, verify
   `RingRacersPortable.exe` itself shows the custom icon in Windows Explorer

### Distribution (`--zip` / `--paf`)

1. `bash build.sh --zip` → verify `dist/RingRacersPortable_<version>.zip` exists
2. `bash build.sh --paf` (Windows only) → verify a `.paf.exe` lands in `dist/`
