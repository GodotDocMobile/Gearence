# Gearence Tools

Maintenance scripts for fetching or building the precompiled **Isar** documentation databases used by the Gearence app.

There are two workflows:

1. **Fetch precompiled Isar files** (recommended for app development).
2. **Build Isar files from Godot source** (used by the docs publishing workflow).

---

## Prerequisites

- Flutter/Dart SDK (Dart 3).
- Network access (for fetching precompiled files).
- For building databases: Linux/Windows with a local **Godot Engine** git checkout (CI uses Ubuntu).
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

The build script requires the native Isar library. It automatically uses the
library bundled with the `isar_plus_flutter_libs` package (Linux
`libisar_plus.so` / Windows `isar_plus.dll`), so its ABI always matches the
resolved `isar_plus` version. If no bundled library is found, it falls back to
`libisar_plus.so` / `libisar.so` in the current working directory.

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
https://dist.gearence.com/dist.json
```

and syncs:

- `assets/config.json`
- `assets/godot_2_0.isar` … `assets/godot_4_8.isar` (one per supported version)

Files are only downloaded when missing or when their local SHA-256 differs from
the manifest. Every download is verified against the manifest SHA-256 before
being written. The manifest and all database files are served from
`https://dist.gearence.com/` (Cloudflare R2).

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
| `-v, --verbose` | Print detailed per-class and per-locale progress (default output is a summary per version) |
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

By default it prints a concise summary per version (classes, icons,
translations, locales, file size, elapsed time). Pass `--verbose` to also print
each XML file, SVG copy, and translation locale as it is processed.

After all versions finish, it removes the temporary database and writes:

- `config.json` — documentation update date and translation locales per branch.
- `dist.json` (only with `--dist`) — manifest of all generated files with
  SHA-256 checksums, sizes, and download URLs under
  `https://dist.gearence.com/`.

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

The docs compile workflow lives in this repository at
`.github/workflows/compile-docs.yml`. It runs weekly (Mondays at 03:15 UTC) and
can also be started manually or via a `content_updated` repository dispatch.

It:

1. Checks out this repository and `godotengine/godot`.
2. Runs `tools/package_document.dart --godot_path godot_repo --output assets --dist`.
3. Uploads the generated `godot_*.isar` files and `config.json` to a Cloudflare
   R2 bucket, then uploads `dist.json` last so clients never see a manifest
   pointing at missing files.
4. Verifies that `https://dist.gearence.com/dist.json` is publicly reachable.

Required GitHub Actions repository secrets:

| Secret | Description |
| --- | --- |
| `R2_ACCOUNT_ID` | Cloudflare account ID |
| `R2_ACCESS_KEY_ID` | R2 API token access key ID |
| `R2_SECRET_ACCESS_KEY` | R2 API token secret access key |
| `R2_BUCKET` | R2 bucket name (e.g. `gearence-dist-assets`) |

The bucket is exposed at `https://dist.gearence.com` via a Cloudflare R2 custom
domain. `tools/fetch_isar.dart` reads the published `dist.json` from there to
sync local databases.

## Troubleshooting

- **Native Isar library missing / wrong platform**: `package_document.dart`
  uses the library bundled with `isar_plus_flutter_libs` for Linux/Windows.
  On other platforms or offline machines, provide a compatible Isar native
  library as `libisar_plus.so` or `libisar.so` in the working directory.
- **Some versions skipped**: the corresponding branch was not found in the
  Godot checkout. Fetch all remote branches (see Requirements above) or check
  the branch name against `godotVersions`.
- **Godot checkout changed branch**: expected — the script force-checks out each
  version branch. Use a dedicated clone.
- **Precompiled download fails or has a bad hash**: `fetch_isar.dart` verifies
  SHA-256 before writing and refuses mismatched downloads. Retry, or use
  `--force` to redownload everything. The manifest is served from
  `https://dist.gearence.com/dist.json`.
- **App still shows old docs after replacing `assets/`**: the app copies a
  bundled `.isar` file into its documents directory when the file is missing or
  the app build number is newer. Bump the build number or clear the app's data
  to force a fresh copy.
