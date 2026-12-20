# Gearence Tools

Maintenance scripts for fetching or building the precompiled **Isar** documentation databases used by the Gearence app.

There are two workflows:

1. **Fetch precompiled Isar files** (recommended for app development).
2. **Build Isar files from Godot source** (used by the docs publishing workflow).

---

## Prerequisites

- Flutter/Dart SDK (Dart 3).
- Network access (for fetching precompiled files or downloading the Isar native library).
- For building databases: Linux x64 with a local **Godot Engine** git checkout.
- Install tool dependencies from the repository root:

```bash
cd Gearence
flutter pub get
flutter pub get -C tools/
```

Or from inside `tools/`:

```bash
cd Gearence/tools
flutter pub get
```

The build script requires `libisar.so` (Isar's native Linux x64 library). If it is
missing from the current working directory, `package_document.dart` downloads it
automatically with `download_isar_plus_lib.dart` and places it at `./libisar.so`.
For offline builds, place a Linux x64 `libisar.so` in the directory you run the
script from (`tools/` or the repository root).

---

## 1. Fetch precompiled Isar files

Use this when you only want to run or develop the Flutter app and do not want to
check out the Godot source tree.

```bash
cd Gearence
dart run tools/fetch_isar.dart --output assets/
```

This downloads the manifest from:

```text
https://godotdocmobile.github.io/dist-assets/dist.json
```

and syncs:

- `assets/config.json`
- `assets/godot_2_0.isar` … `assets/godot_4_8.isar` (one per supported version)

Files are only downloaded when missing or when their local SHA-256 differs from
the manifest. Every download is verified against the manifest SHA-256 before
being written.

### Options

| Option | Description |
| --- | --- |
| `-o, --output <dir>` | Output directory (default: current directory) |
| `-f, --force` | Re-download all files even if local hashes match |
| `-h, --help` | Show usage |

> The generated `.isar` and `config.json` files are gitignored. The app bundles
> them from `assets/` at build time.

---

## 2. Build Isar files from Godot source

Use this to regenerate the databases from the official
[`godotengine/godot`](https://github.com/godotengine/godot) repository.

### Requirements

- A dedicated clone of the Godot repository. **The script force-switches
  branches**, so do not point it at a checkout with uncommitted work.
- Branches for every version listed in `godotVersions` (`lib/constants/keys.dart`):
  `2.0`, `2.1`, `3.0`–`3.6`, `4.0`–`4.8`. The script checks out
  `origin/<version>` when available, otherwise a local `<version>` branch.
  If `origin/<version>` is missing, fetch all branches first:

```bash
cd /path/to/godot
git fetch origin '+refs/heads/*:refs/remotes/origin/*'
```

### Run

From the Gearence repository root:

```bash
cd Gearence
flutter pub get && flutter pub get -C tools/

dart run tools/package_document.dart \
  --godot_path ../godot \
  --output assets \
  --dist
```

Or from inside `tools/`:

```bash
cd Gearence/tools
dart run package_document.dart \
  --godot_path ../../godot \
  --output ../assets \
  --dist
```

### Options

| Option | Description |
| --- | --- |
| `--godot_path <path>` | **Required.** Path to the Godot Engine git repository |
| `-o, --output <dir>` | Output directory (default: current directory) |
| `--skip_pull` | Skip `git fetch --all --prune` before processing |
| `-d, --dist` | Also generate `dist.json` with SHA-256 hashes, sizes, and URLs |
| `-h, --help` | Show usage |

### What it does

For each version in `godotVersions`:

1. Runs `git fetch --all --prune` (unless `--skip_pull` is passed).
2. Checks out `origin/<version>` (or local `<version>`) using
   `git checkout -f -B <version>`.
3. Parses the documentation:
   - **Godot < 3.0**: reads `doc/base/classes.xml` and icons from
     `editor/icons/source/`.
   - **Godot ≥ 3.0**: reads `doc/classes/**/*.xml` and
     `modules/**/doc_classes/*.xml`, plus icons from `editor/icons/`.
   - **Godot ≥ 3.4**: parses `doc/translations/*.po` into translation records
     and records the available locales for that branch in `config.json`.
   - Builds inheritance chains and node category tags.
4. Writes the temporary database `godot_temp.isar`, compacts it, and saves the
   final file as `godot_<major>_<minor>.isar`.

After all versions finish, it removes the temporary database and writes:

- `config.json` — documentation update date and translation locales per branch.
- `dist.json` (only with `--dist`) — manifest of all generated files with
  SHA-256 checksums, sizes, and download URLs under
  `https://godotdocmobile.github.io/dist-assets/`.

### Output

```text
assets/
  config.json
  godot_2_0.isar
  godot_2_1.isar
  godot_3_0.isar
  ...
  godot_4_8.isar
  dist.json        # only with --dist
```

---

## Publishing precompiled assets

The docs publishing workflow lives in the
[`GodotDocMobile.github.io`](https://github.com/GodotDocMobile/GodotDocMobile.github.io)
repository at `.github/workflows/build-and-deploy.yml`.

It runs weekly (Mondays at 03:15 UTC) and on pushes/manual dispatch:

1. Checks out the Pages repo, this app repo, and `godotengine/godot`.
2. Runs `tools/package_document.dart --godot_path ../godot_repo --output assets --dist`.
3. Moves the generated `assets/` directory to `static/dist-assets/`.
4. Builds and deploys the SvelteKit site to GitHub Pages.

The published files are served from:

```text
https://godotdocmobile.github.io/dist-assets/
```

`tools/fetch_isar.dart` reads that directory's `dist.json` to sync local
databases.

---

## Helper: `download_isar_plus_lib.dart`

Contains `downloadIsarPlusLinux(version: ..., targetPath: ...)`, which downloads
the Linux x64 Isar Plus native library from
[`ahmtydn/isar_plus`](https://github.com/ahmtydn/isar_plus) releases and saves
it as `libisar.so` with executable permissions. `package_document.dart` calls it
automatically when `libisar.so` is missing.

---

## Troubleshooting

- **`libisar.so` missing / wrong platform**: `package_document.dart` downloads
  the Linux x64 library automatically. On other platforms or offline machines,
  provide a compatible Isar native library as `libisar.so` in the working
  directory.
- **Some versions skipped**: the corresponding branch was not found in the
  Godot checkout. Fetch all remote branches (see Requirements above) or check
  the branch name against `godotVersions`.
- **Godot checkout changed branch**: expected — the script force-checks out each
  version branch. Use a dedicated clone.
- **Precompiled download fails or has a bad hash**: `fetch_isar.dart` verifies
  SHA-256 before writing and refuses mismatched downloads. Retry, or use
  `--force` to redownload everything.
- **App still shows old docs after replacing `assets/`**: the app copies a
  bundled `.isar` file into its documents directory when the file is missing or
  the app build number is newer. Bump the build number or clear the app's data
  to force a fresh copy.
