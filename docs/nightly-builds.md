# ADD Ani Nightly builds

The Nightly flavor is the preview channel the ADD Launcher installs beside stable ADD Ani:
one app, two channels, no shared state. Everything here is switched off in CI (no schedule, no
release branch, no signing); this page describes what exists and how to exercise it.

## The contract

| Item | Value |
|---|---|
| Build switch | `ADD_ANI_BUILD_CHANNEL=nightly-v1` makes `build.rs` emit `cfg(add_ani_nightly_v1)`. Unset, empty or `stable` is stable; anything else is a build error. |
| Version | `ADD_ANI_VERSION=X.Y.Z-nightly.YYYYMMDD.<run>.<attempt>.g<sha12>`, with `ADD_ANI_BUILD_SHA` (40 hex) and `ADD_ANI_BUILD_DATE` (`YYYY-MM-DD`) that must match it. A nightly build without them fails in `build.rs`. |
| Version query | `--version`, `-V`, and the Launcher's `--launch-profile nightly-v1 --profile-root <abs> --version` print exactly `ADD Ani <version> (nightly-v1)` on stdout, nothing on stderr, exit 0 — before logging, the profile check, IPC or any window. `ADD Ani Nightly` is the display name (window title, Windows ProductName, desktop `Name=`), never part of this line. |
| Launch | `--launch-profile nightly-v1 --profile-root <abs> -- [files…]`, as separate tokens. A nightly build without a profile is refused in a native dialog ("Open ADD Ani Nightly from ADD Launcher"); a stable build refuses the profile. |
| Identities | Package, macOS bundle and Launcher: `com.addindividualsolutions.add-ani.nightly`. Window/Wayland app id and Windows AUMID: `com.addindividualsolutions.add-ani.nightly-v1`. Two different strings; `src/platform.rs` keeps both. |
| Assets | `add-ani-<v>-windows-x86_64-nightly.unsigned.zip` (the compiler's intermediate), `add-ani-<v>-linux-x86_64-nightly.tar.gz` (`add-ani` the launcher, `add-ani-bin` the GUI, the icon and the notices), `add-ani-<v>-macos-aarch64-nightly.zip` holding `ADD Ani Nightly.app`. GUI only: no `add-ani-cli`, portable marker, `.desktop`, DMG, associations or URL types. |

## Data

Nightly writes **everything** into the profile root the Launcher names, and nowhere else:

| State | Path inside the profile | Source |
|---|---|---|
| Preferences | `prefs.json` | `platform::config_dir` |
| Recovery and autosave | `Recovery/` | `platform::recovery_dir` |
| Start-up log | `Logs/` | `platform::log_dir` |
| Plug-ins | `plugins/` | `platform::plugins_dir` |
| Templates, saved commands, themes | `Templates/`, `Commands/`, `themes/` | `platform::templates_dir`, `commands_dir`, `themes_dir` |
| Start-screen thumbnails | `Thumbnails/` | `platform::save_thumbnail` |
| User guide (cache) | `Cache/guide-<version>/` | `platform::guide_dir` |
| Nightly session health | `nightly-session.json`, `nightly-session.lock` | `src/nightly_session.rs` |

`platform::placement()` is the one switch: a validated profile replaces the portable and installed
layouts wholesale, so every folder above follows it and stable's is never read. The profile is
validated before the first folder is created (`src/profile_root.rs`): it must not overlap stable's
`%APPDATA%\ADD Ani`, `%LOCALAPPDATA%\ADD Ani`, `Library/{Application Support,Caches,Preferences}/
ADD Ani`, `$XDG_{CONFIG,DATA,CACHE,STATE}_HOME/add-ani`, the Flatpak folder
`~/.var/app/com.addindividualsolutions.add-ani`, `/usr/bin/add-ani`, `/usr/local/bin/add-ani`,
`/opt/add-ani`, or the installation (the `.app` on macOS); it must not be inside a portable copy
(`add-ani-portable`) or one of its `data` folders; every entry in the profile must resolve inside
it (no symlinked `Recovery`); and it is refused when `ADD_ANI_RECOVERY_DIR`,
`ADD_ANI_TEMPLATES_DIR`, `ADD_ANI_COMMANDS_DIR`, `ADD_ANI_THEMES_DIR`, `ADD_ANI_LOG_DIR` or
`ADD_ANI_PLUGINS` is inherited, or when a native build inherits another app's `FLATPAK_ID`
(the Nightly Flatpak itself is allowed, and its profile must stay in its own home).

No single-instance socket exists in ADD Ani (a second launch is a second window); the control
port's `control.json` is not written either, because Nightly never opens the control port.

## Building

```sh
# Windows (PowerShell; the unsigned intermediate the signer consumes)
$env:ADD_ANI_BUILD_CHANNEL='nightly-v1'; $env:ADD_ANI_VERSION='0.3.0-nightly.20261124.17.1.gabcdef012345'
$env:ADD_ANI_BUILD_SHA='abcdef0123456789abcdef0123456789abcdef01'; $env:ADD_ANI_BUILD_DATE='2026-11-24'
pwsh packaging/windows/package.ps1 -Arch x64 -Nightly -BuildOnly

# Linux
bash packaging/linux/nightly.sh --arch x86_64

# macOS (Apple silicon)
bash packaging/macos/nightly.sh --arch aarch64
bash packaging/macos/nightly-verify.sh --expect unsigned --input dist/add-ani-<v>-macos-aarch64-nightly.zip
```

All three read the same four `ADD_ANI_*` values plus an absolute `CARGO_TARGET_DIR` and `DIST`
(`packaging/nightly-common.sh`), build only the GUI crate `add-ani` with its default features,
refuse a dirty tree, and never accept signing material. `packaging/nightly-tests.py` runs the
synthetic suites (archive policy, the launcher in all five layouts, plist rendering, the Apple
scripts against stand-in tools); a
three-platform hosted check runs the real scripts with the `full-ci` label
(`.github/workflows/nightly-builds.yml`).

Signing is the trusted step's: `packaging/windows/sign.ps1 -Required`,
`packaging/macos/nightly-sign.sh`, and the Linux key `.github/nightly-linux-signing-key.asc`
(byte-identical to `release-signing-key.asc` in the stable release assets; fingerprint
`2B76741B414AAD6CD33E631213A005C0B9D7C3ED`).

## Distribution wrappers

The plain nightly `.tar.gz` starts through `packaging/linux/nightly-launch.sh`, which is
craft-common-actions's canonical launcher template (`scripts/nightly-launcher.sh.in`) rendered for
this app's registry row: `add-ani` starts `add-ani-bin` beside it on the nightly-v1 profile under
the Nightly package identity, and both `--version` and `-V` reach the GUI as one plain `--version`.
The shared nightly producer accepts that entry point only byte for byte as rendered.

The distro formats install `packaging/linux/nightly-package-launch.sh`, which starts the program the
flavor's way in their own profile folder:

```sh
exec <real-program> --launch-profile nightly-v1 --profile-root "${XDG_DATA_HOME:-$HOME/.local/share}/add-ani-nightly/profile" -- "$@"
```

| Format | Installs the launcher as | Real program |
|---|---|---|
| `.deb` / `.rpm` | `/usr/bin/add-ani-nightly` | `/usr/lib/add-ani-nightly/add-ani` |
| nightly `.tar.gz` (Launcher) | `add-ani` (the canonical template) | `add-ani-bin` beside it |
| AppImage | `$APPDIR/AppRun` (a script, not a symlink) | `$APPDIR/usr/bin/add-ani` |
| Arch handoff | `bin/add-ani` (shipped) | `bin/.add-ani-nightly/add-ani` |
| Flatpak | `/app/bin/add-ani-nightly` (the bundle's `command:`) | `/app/bin/add-ani-bin` |

The profile is a sibling of stable's data folder, never inside it and never containing it, and
`add-ani --version` from the tar (or `add-ani-nightly --version` from a package) answers the
Launcher's own query form. A command line that already carries `--launch-profile` goes straight to
the program instead of being wrapped twice, and only the deb/rpm layout looks in
`/usr/lib/add-ani-nightly`; a bundle never trusts a folder beside its mount. A package whose
launcher cannot put arguments in front of the person's own may name the root in
`ADD_ANI_PROFILE_ROOT` instead; nothing here uses it, only a nightly build reads it, it is
validated exactly like the Launcher's root, and it may not be combined with
`--launch-profile`/`--profile-root`.

## Callers and policy

ADD Ani's fork does not build or sign nightlies. Upstream's nightly callers (`nightly.yml`,
`nightly-sign.yml`, `nightly-builds.yml`), its installed signing policy and Linux signing key, and
their contract tests (`packaging/nightly-release-tests.py`) are storytold's and are not part of
this fork; its one workflow is `.github/workflows/build.yml` (see `tools/add-sync/README.md`). The
packaging scripts above stay as upstream wrote them, for a later sync.
