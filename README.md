# Sonic 3 A.I.R. Portable (PortableApps.com)

A [PortableApps.com](https://portableapps.com/) package for [Sonic 3 Angel Island Revisited](https://sonic3air.org) — a fan-remaster of Sonic 3 & Knuckles.

The game runs entirely from a USB drive (or any portable folder) without leaving traces on the host machine.

## Quick start

### 1. Configure

```bash
cp .env.example .env
```

Optionally set `ROM_PATH` in `.env` to your Sonic 3 & Knuckles ROM file. The ROM is not included — see the [ROM guide](https://docs.google.com/document/d/1oSud8dJHvdfrYbkGCfllAOp3JuTks7z4K5SwtVkXkx0). Without it the package still builds, but the game won't start.

### 2. Build

```bash
bash build.sh              # fetch + generate icons + package
bash build.sh --zip        # ...and create a distributable ZIP in dist/
bash build.sh --paf        # ...and create a .paf.exe installer in dist/ (Windows only)
bash build.sh --zip --paf  # all three
```

The script downloads dependencies automatically (game + template) if missing, copies the ROM into `Data/` if provided, generates a custom icon if `ICON_PATH` is set, and assembles the package into `build/Sonic3AIRPortable/`.

You can also run the steps separately:

```bash
bash src/scripts/fetch.sh     # Download dependencies + ROM
bash src/scripts/icon.sh      # Generate icons from ICON_PATH (no-op if unset)
bash src/scripts/package.sh   # Assemble the package
bash src/scripts/launcher.sh  # Print the manual icon-embedding step (no-op if ICON_PATH unset)
bash src/scripts/zip.sh       # Create dist/Sonic3AIRPortable_<version>_no-rom.zip
bash src/scripts/paf.sh       # Create the .paf.exe installer (Windows only)
```

### 3. (Optional) Embed the custom icon in the exe

If `ICON_PATH` is set, `build.sh` prints a **manual step**: drag the
`build/Sonic3AIRPortable/` folder onto `PortableApps.comLauncherGenerator.exe`
(the tool's path is resolved/downloaded automatically and printed for you)
and follow its wizard. This can't be scripted — the Generator has no
silent/CLI mode. Without this step, `App/AppInfo/appicon*` (help page, PA.c
Platform listing, `.paf.exe`) get the custom icon automatically, but
`Sonic3AIRPortable.exe`'s own file icon (shown in Windows Explorer) keeps the
template's default until you run the Generator on it.

### 4. Run

Launch `build/Sonic3AIRPortable/Sonic3AIRPortable.exe` on Windows.

## .env variables

| Variable              | Default                | Description                                        |
| ---------------------- | ---------------------- | -------------------------------------------------- |
| `ROM_PATH`             | *(empty)*              | Path to your `Sonic_Knuckles_wSonic3.bin` ROM file |
| `GAME_VERSION`         | `v24.02.02.0-stable`  | Sonic 3 A.I.R. GitHub release tag                  |
| `TEMPLATE_VERSION`     | `3.9.0`                | PortableApps.com template version                  |
| `ICON_PATH`            | *(empty)*              | Path or URL to a PNG/ICO to use as the app icon (replaces the template placeholders). Requires ImageMagick |
| `PA_LAUNCHER_PATH`     | *(empty)*              | Path to `PortableApps.comLauncherGenerator.exe`, used for the manual icon-embedding step above. Auto-detected/downloaded if empty |
| `PA_LAUNCHER_VERSION`  | `2.2.9`                | PortableApps.com Launcher version to download if the tool isn't found locally |
| `PA_TOOL_PATH`         | *(empty)*              | Path to `PortableApps.comInstaller.exe`, used by `--paf`/`paf.sh`. Auto-detected/downloaded if empty |
| `PA_INSTALLER_VERSION` | `3.9.0`                | PortableApps.com Installer version to download if the tool isn't found locally |

Windows paths (backslashes and/or spaces) must be wrapped in double quotes in `.env`, e.g. `ROM_PATH="C:\Users\me\Sonic 3 - AIR\rom.bin"` — it's sourced by bash, and an unquoted backslash or space silently breaks the value.

## Prerequisites

- Bash (WSL, Git Bash, or similar)
- `curl`, `unzip`, `rsync`, `sed`, `grep`
- `imagemagick` (optional — only needed if `ICON_PATH` is set)
- [PortableApps.com Launcher Generator](https://portableapps.com/apps/development/portableapps.com_launcher) (optional — only for the manual icon-embedding step above; auto-downloaded if missing, requires 7-Zip to auto-extract)
- `zip` (optional — only needed for `--zip`/`zip.sh`)
- 7-Zip (`7z`) (optional — only needed if the PortableApps.com Installer or Launcher Generator aren't found locally and need to be auto-downloaded)

To check and install missing packages:

```bash
bash src/scripts/setup.sh
```

## Documentation

See [`docs/architecture.md`](docs/architecture.md) for project structure, key files, version management, and customization details.

## License

- **Sonic 3 A.I.R.** — Freeware by Eukaryot, non-commercial use only
- **PortableApps.com Launcher** — GPL (see `Other/Source/LauncherLicense.txt`)
- **This packaging** — CC BY-NC-SA 4.0
