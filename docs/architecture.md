# Architecture

## How it works

Sonic 3 A.I.R. stores its user data (saves, settings, mods) in `%APPDATA%\Sonic3AIR`.

The PortableApps.com Launcher handles portability by:

1. **On launch** — Moving `Data/UserData/` to `%APPDATA%\Sonic3AIR` so the game finds its saves/settings where it expects them. Moving `Data/Sonic_Knuckles_wSonic3.bin` to `App/Sonic3AIR/` so the game finds the ROM next to its executable.
2. **On exit** — Moving both back to `Data/` and cleaning up the empty AppData folder.

No registry keys are used. The ROM location is handled by `[FilesMove]`, so no path rewriting in `config.json` is needed.

## Project structure

```text
.
├── build.sh                 # Orchestrator (prerequisites + build)
├── .env.example             # Build configuration template
├── src/
│   ├── scripts/
│   │   ├── config.sh        # Shared variables (loaded by other scripts)
│   │   ├── fetch.sh         # Download dependencies + ROM
│   │   ├── icon.sh          # Generate app icons from ICON_PATH (optional)
│   │   ├── launcher.sh      # Locate/download the Launcher Generator + print manual icon step (optional)
│   │   ├── package.sh       # Assemble the package
│   │   ├── zip.sh           # Create a distributable ZIP (--zip)
│   │   ├── paf.sh           # Create a .paf.exe installer (--paf, Windows only)
│   │   └── setup.sh         # Check and install required system packages
│   └── template/            # Package source files (override the PA.c template)
│       ├── App/AppInfo/
│       │   ├── appinfo.ini      # Package metadata
│       │   ├── installer.ini    # Installer config
│       │   └── Launcher/
│       │       └── Sonic3AIRPortable.ini  # Launcher config (key file)
│       ├── Other/Source/
│       │   ├── Sonic3AIRPortable.ini      # User config template
│       │   └── Readme.txt                 # End-user documentation
│       └── help.html            # Help page
├── docs/
│   └── architecture.md      # This file
├── resources/               # Downloaded automatically
│   ├── Sonic 3 A.I.R/      # Game files (without ROM)
│   ├── icon_generated/      # Generated icons (from ICON_PATH, if set)
│   ├── PortableApps.comInstaller/    # Cached Installer tool (from paf.sh)
│   ├── PortableApps.comLauncher/     # Cached Launcher Generator (from launcher.sh)
│   └── PortableApps.com_Application_Template_3.9.0/
├── build/                   # Build output (generated)
│   └── Sonic3AIRPortable/   # Ready-to-use portable package
└── dist/                    # --zip / --paf output (generated)
    ├── Sonic3AIRPortable_<version>_no-rom.zip
    └── Sonic3AIRPortable_<version>.paf.exe
```

## Scripts

| Script                     | Role                                                              |
| -------------------------- | ----------------------------------------------------------------- |
| `build.sh`                      | Orchestrator — runs fetch, icon, package, then launcher               |
| `src/scripts/setup.sh`          | Checks and installs required system packages                         |
| `src/scripts/config.sh`         | Shared configuration — loads `.env`, defines all paths and URLs      |
| `src/scripts/fetch.sh`          | Downloads template + game if missing, copies ROM from `ROM_PATH`     |
| `src/scripts/icon.sh`           | Generates app icons from `ICON_PATH` if set (no-op otherwise)        |
| `src/scripts/package.sh`        | Assembles the package from `resources/` and `src/template/` into `build/` |
| `src/scripts/launcher.sh`       | If `ICON_PATH` is set, locates/downloads the Launcher Generator and prints the manual step to embed the icon in the exe |
| `src/scripts/zip.sh`            | Zips `build/Sonic3AIRPortable/` into `dist/` (run via `build.sh --zip` or standalone) |
| `src/scripts/paf.sh`            | Runs the PortableApps.com Installer against `build/Sonic3AIRPortable/` to produce a `.paf.exe` in `dist/` (Windows only; run via `build.sh --paf` or standalone) |

`config.sh` is sourced (not executed) by the other scripts. All variables are defined there.

## Key files

| File                                              | Role                                                        |
| ------------------------------------------------- | ----------------------------------------------------------- |
| `.env`                                            | Build configuration (ROM path, versions)                    |
| `src/template/App/AppInfo/Launcher/Sonic3AIRPortable.ini`  | Portability mechanism — ROM and userdata moves, cleanup      |
| `src/template/App/AppInfo/appinfo.ini`                     | Package metadata (name, category, version, license)         |
| `resources/Sonic 3 A.I.R/data/metadata.json`      | Game version source (auto-read at build time)               |
| `build/Sonic3AIRPortable/App/AppInfo/appinfo.ini` | Built package version (patched from game metadata)          |

`.env` is loaded by `config.sh` via `source <(grep ... | tr -d '\r')` — plain
bash sourcing, not a `.env` parser. Any value with a backslash or a space
(Windows paths) **must** be wrapped in double quotes, or bash silently mangles
it: unquoted backslashes get stripped (`C:\Users\me` → `CUsersme`), and an
unquoted space splits the value into extra words, which can crash `set -e`
scripts entirely (a bare `-` in a path segment gets interpreted as a command).

## Version management

The build summary shows all version info:

```text
Versions:
  Sonic 3 A.I.R.     : 24.02.02.1 (release: v24.02.02.0-stable)
  PA.c Template      : 3.9.0
  Package (appinfo)  : 24.02.02.1 (PackageVersion=24.2.2.1)
```

- **Sonic 3 A.I.R. version** — read from `resources/Sonic 3 A.I.R/data/metadata.json` (`Version` field)
- **Template version** — from `TEMPLATE_VERSION` in `.env`
- **Package version** — written into `build/Sonic3AIRPortable/App/AppInfo/appinfo.ini` (`PackageVersion` and `DisplayVersion`), auto-patched from the game metadata at build time

To check versions after a build without rebuilding:

```bash
# Game version
python3 -c "import json; print(json.load(open('resources/Sonic 3 A.I.R/data/metadata.json'))['Version'])"

# Package version (in built output)
grep 'Version=' build/Sonic3AIRPortable/App/AppInfo/appinfo.ini
```

## Build steps detail

### `src/scripts/fetch.sh`

1. Download the PortableApps.com template from SourceForge if missing
2. Download Sonic 3 A.I.R. from GitHub releases if missing
3. Copy ROM from `ROM_PATH` if set, or warn if missing
4. Validate that all required directories exist

### `src/scripts/icon.sh`

1. No-op if `ICON_PATH` is unset
2. Download it if it's a URL, otherwise use the local file
3. Generate `appicon_16/32/75/128.png` + `appicon.ico` into `resources/icon_generated/` with ImageMagick

### `src/scripts/package.sh`

1. Read game version from `data/metadata.json`
2. Clean and create `build/Sonic3AIRPortable/`
3. Copy launcher `.exe` (renamed from template)
4. Copy game files (excluding `bonus/` — ~23 MB of dev tools not needed to play)
5. Copy and patch `appinfo.ini` with game version
6. Copy icons — generated ones from `icon.sh` if present, else template placeholders
7. Create `DefaultData/UserData/` skeleton for first launch
8. Copy help page and Other/ assets
9. Print summary with versions, ROM status, and size

### `src/scripts/launcher.sh`

1. No-op if `ICON_PATH` is unset
2. Locate `PortableApps.comLauncherGenerator.exe` (`PA_LAUNCHER_PATH` → common install paths → local cache → download)
3. Print the manual drag-and-drop step (see [Icon](#icon) below) — does not run the tool

### `src/scripts/zip.sh`

1. Error if `build/Sonic3AIRPortable/` doesn't exist yet
2. Read `DisplayVersion` from the built `appinfo.ini`
3. Zip the whole build folder into `dist/Sonic3AIRPortable_<version>_no-rom.zip`

### `src/scripts/paf.sh`

1. Error if not running on Windows (Git Bash/MSYS2/WSL) or if the build is missing
2. Locate `PortableApps.comInstaller.exe` (`PA_TOOL_PATH` → common install paths → local cache → download + 7-Zip extract)
3. Run it against `build/Sonic3AIRPortable/` (converted to a Windows path) to generate a `.paf.exe`
4. Move the result into `dist/`

## ROM

The ROM (`Sonic_Knuckles_wSonic3.bin`) is separate from the game download. Set `ROM_PATH` in `.env` and the build script copies it automatically into `Data/` of the portable package.

The launcher moves it to `App/Sonic3AIR/` at launch (where the game expects it) and moves it back to `Data/` on exit. If the ROM is absent the package still builds, but the game won't start.

Guide: [How to get the ROM (post-delist)](https://docs.google.com/document/d/1oSud8dJHvdfrYbkGCfllAOp3JuTks7z4K5SwtVkXkx0)

## Icon

Set `ICON_PATH` in `.env` to a local PNG/ICO file or a URL.

1. `src/scripts/icon.sh` downloads it if needed, then uses ImageMagick to
   generate `appicon_16/32/75/128.png` and a multi-resolution `appicon.ico`
   into `resources/icon_generated/`.
2. `package.sh` copies these into `build/Sonic3AIRPortable/App/AppInfo/`
   instead of the template placeholders when present. This alone updates the
   icon shown in the help page, the PA.c Platform app listing, and the
   `.paf.exe` installer.
3. `src/scripts/launcher.sh` locates (or downloads) the **PortableApps.com
   Launcher Generator** and prints a manual step — it does **not** run the
   Generator itself. The Generator is a Windows wizard with no silent/CLI
   mode, so this can't be scripted.

**Manual step (required to change the exe's own file icon):** drag
`build/Sonic3AIRPortable/` onto `PortableApps.comLauncherGenerator.exe` (path
printed by `launcher.sh`, or set explicitly via `PA_LAUNCHER_PATH`) and follow
the wizard. It reads `App/AppInfo/Launcher/*.ini` + `App/AppInfo/appicon.ico`
from the app directory and recompiles `Sonic3AIRPortable.exe`, embedding the
icon as the exe's own PE resource — this is what Windows Explorer displays,
and it can only be set at compile time, not by swapping the `.ico` file
alongside it. Skipping this step leaves the exe with the template's default
icon even though `App/AppInfo/appicon*` were updated.

If `ICON_PATH` is unset or ImageMagick isn't installed, the build falls back
to the template's default icons and `launcher.sh` is a no-op.

## Customization

- **User config**: Copy `Other/Source/Sonic3AIRPortable.ini` next to `Sonic3AIRPortable.exe` to override launcher settings (splash screen, run locally, etc.).

## Testing

1. Run `build/Sonic3AIRPortable/Sonic3AIRPortable.exe` on Windows
2. Verify `%APPDATA%\Sonic3AIR` is created while the game runs
3. Close the game
4. Verify `Data/UserData/` contains the saves and settings
5. Verify `Data/Sonic_Knuckles_wSonic3.bin` is back in `Data/`
6. Verify `%APPDATA%\Sonic3AIR` no longer exists

### Icon (if `ICON_PATH` is set)

1. Inspect `resources/icon_generated/appicon.ico` and `appicon_*.png` — each
   should be a single file per size (a multi-frame `.ico`/`.png` source that
   got split into `appicon_16-0.png`, `-1.png`, ... means `icon.sh` didn't
   pick a single frame correctly)
2. Extract a couple of frames to check they're sharp, not blurry/upscaled:
   `convert build/Sonic3AIRPortable/App/AppInfo/appicon.ico[4] /tmp/check.png`
3. Verify `build/Sonic3AIRPortable/App/AppInfo/appicon*` match the generated
   ones (help page / PA.c Platform listing / `.paf.exe` icon)
4. After running the manual `launcher.sh` step, verify
   `Sonic3AIRPortable.exe` itself shows the custom icon in Windows Explorer

### Distribution (`--zip` / `--paf`)

1. `bash build.sh --zip` → verify `dist/Sonic3AIRPortable_<version>_no-rom.zip` exists and does **not** contain `Data/Sonic_Knuckles_wSonic3.bin` (only build with `ROM_PATH` unset before zipping if this must be shared publicly)
2. `bash build.sh --paf` (Windows only) → verify a `.paf.exe` lands in `dist/`
