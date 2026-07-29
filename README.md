# Ring Racers Portable (PortableApps.com)

A [PortableApps.com](https://portableapps.com/) package for [Dr. Robotnik's Ring Racers](https://kartkrew.org) — a free kart racing fangame built on the SRB2Kart / Sonic Robo Blast 2 engine.

The game runs entirely from a USB drive (or any portable folder) without leaving traces on the host machine.

## Quick start

### 1. Configure

```bash
cp .env.example .env
```

Defaults work out of the box — no game files to provide yourself, unlike Sonic 3 A.I.R. (no ROM).

### 2. Build

```bash
bash build.sh              # fetch + generate icons + package
bash build.sh --zip        # ...and create a distributable ZIP in dist/
bash build.sh --paf        # ...and create a .paf.exe installer in dist/ (Windows only)
bash build.sh --zip --paf  # all three
```

The script downloads dependencies automatically (game + template) if missing, generates a custom icon if `ICON_PATH` is set, and assembles the package into `build/RingRacersPortable/`.

You can also run the steps separately:

```bash
bash src/scripts/fetch.sh     # Download the template + Ring Racers
bash src/scripts/icon.sh      # Generate icons from ICON_PATH (no-op if unset)
bash src/scripts/package.sh   # Assemble the package
bash src/scripts/launcher.sh  # Print the manual icon-embedding step (no-op if ICON_PATH unset)
bash src/scripts/zip.sh       # Create dist/RingRacersPortable_<version>.zip
bash src/scripts/paf.sh       # Create the .paf.exe installer (Windows only)
```

### 3. (Optional) Embed the custom icon in the exe

If `ICON_PATH` is set, `build.sh` prints a **manual step**: drag the
`build/RingRacersPortable/` folder onto `PortableApps.comLauncherGenerator.exe`
(the tool's path is resolved/downloaded automatically and printed for you)
and follow its wizard. This can't be scripted — the Generator has no
silent/CLI mode. Without this step, `App/AppInfo/appicon*` (help page, PA.c
Platform listing, `.paf.exe`) get the custom icon automatically, but
`RingRacersPortable.exe`'s own file icon (shown in Windows Explorer) keeps
the template's default until you run the Generator on it.

### 4. Run

Launch `build/RingRacersPortable/RingRacersPortable.exe` on Windows.

## .env variables

| Variable               | Default   | Description                                        |
| ----------------------- | --------- | -------------------------------------------------- |
| `GAME_VERSION`          | `v2.4`    | Ring Racers GitHub release tag                     |
| `TEMPLATE_VERSION`      | `3.9.0`   | PortableApps.com template version                  |
| `ICON_PATH`             | *(empty)* | Path or URL to a PNG/ICO to use as the app icon (replaces the template placeholders). Requires ImageMagick |
| `PA_LAUNCHER_PATH`      | *(empty)* | Path to `PortableApps.comLauncherGenerator.exe`, used for the manual icon-embedding step above. Auto-detected/downloaded if empty |
| `PA_LAUNCHER_VERSION`   | `2.2.9`   | PortableApps.com Launcher version to download if the tool isn't found locally |
| `PA_TOOL_PATH`          | *(empty)* | Path to `PortableApps.comInstaller.exe`, used by `--paf`/`paf.sh`. Auto-detected/downloaded if empty |
| `PA_INSTALLER_VERSION`  | `3.9.0`   | PortableApps.com Installer version to download if the tool isn't found locally |

Windows paths (backslashes and/or spaces) must be wrapped in double quotes in `.env`, e.g. `PA_TOOL_PATH="C:\PortableApps\PortableApps.comInstaller\PortableApps.comInstaller.exe"` — it's sourced by bash, and an unquoted backslash or space silently breaks the value.

## Prerequisites

- Bash (WSL, Git Bash, or similar)
- `curl`, `unzip`, `unrar`, `rsync`, `sed`, `grep`
- `imagemagick` (optional — only needed if `ICON_PATH` is set)
- [PortableApps.com Launcher Generator](https://portableapps.com/apps/development/portableapps.com_launcher) (optional — only for the manual icon-embedding step above; auto-downloaded if missing, requires 7-Zip to auto-extract)
- `zip` (optional — only needed for `--zip`/`zip.sh`)
- 7-Zip (`7z`) (optional — only needed if the PortableApps.com Installer or Launcher Generator aren't found locally and need to be auto-downloaded)

`unrar` is required (not optional): the official Ring Racers Windows release
is a self-extracting **WinRAR (RAR5)** archive, not a ZIP. `unzip`/`7z` both
mangle most of its files silently (large `.pk3` entries come out as 0-byte
files with "Unsupported Method" — the open-source 7z build's RAR5 codec is
incomplete). `unrar` extracts it correctly.

To check and install missing packages:

```bash
bash src/scripts/setup.sh
```

## Documentation

See [`docs/architecture.md`](docs/architecture.md) for project structure, key files, and customization details.

## License

- **Ring Racers** — Freeware by Kart Krew Dev, non-commercial use only
- **PortableApps.com Launcher** — GPL (see `Other/Source/LauncherLicense.txt`)
- **This packaging** — CC BY-NC-SA 4.0
