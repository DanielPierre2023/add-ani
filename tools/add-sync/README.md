# Upstream sync

`UPSTREAM_COMMIT` is the commit of storytold/anicraft that ADD Ani was last taken from. The weekly
sync reads it, renames the newer upstream changes the same way and merges them, then moves it
forward.

## Renames

| Upstream | ADD Ani |
|---|---|
| AniCraft (display name) | ADD Ani |
| `anicraft` (binaries, packages, folders, kebab ids, MCP server and tool names) | `add-ani` |
| `anicraft_` / `_anicraft` (Rust crate names, snake ids) | `add_ani_` / `_add_ani` |
| `AniCraft<Name>`, `Anicraft<Name>`, `…::AniCraft` (identifiers, WiX ids) | `AddAni<Name>`, `…::AddAni` |
| `anicraft<Name>` (camelCase, e.g. the HTML export's `dataset.anicraftField`) | `addAni<Name>` |
| `AniCraft` as the HTML player's JavaScript namespace (`var AniCraft = …`, `AniCraft.Player`) | `AddAni` (not "ADD Ani", which is not a JavaScript name) |
| `ANICRAFT_` (environment variables) | `ADD_ANI_` |
| `ANICRAFT` (the name in capitals, e.g. a case test) | `ADD-ANI` |
| `_anicraft-cli` (zsh and PowerShell completion files) | `_add-ani-cli` |
| `ai.storyteller.anicraft` (bundle, app and desktop id) | `com.addindividualsolutions.add-ani` |
| storytold/anicraft (any case), getartcraft.com/apps/anicraft | DanielPierre2023/add-ani |
| storytold/craft-libs (Cargo.toml, Cargo.lock, deny.toml) | DanielPierre2023/craft-libs, same revisions |
| `CARGO_BIN_EXE_anicraft…` | `CARGO_BIN_EXE_add-ani…` (Cargo keeps the dash) |
| `Programs\ArtCraft\AniCraft`, MSI suite folder `ArtCraft` | `Programs\ADD\ADD Ani`, `ADD` |
| "ArtCraft Launcher" | "ADD Launcher" |
| Manufacturer Learning Machines LLC, vendor ArtCraft Team | ADD Individual Solutions Ltd |
| `locales/<lang>/anicraft.tsv` (craft-i18n catalogs) | `locales/<lang>/add-ani.tsv` |

"a ADD" / "a add-ani" in English text becomes "an ADD" / "an add-ani". The WiX UpgradeCode and the
`AddAniApp` component GUID are ADD Ani's own and must never take upstream's values. The display
name has a space: quote it in shell scripts (`[[ $x == "ADD Ani" ]]`).

## Kept as upstream wrote them

Documents, user files, plug-ins and other programs depend on these, or the shared craft-libs crates
define them:

- the document format: extension `.anicraft` (any case), MIME `application/x-anicraft`,
  `{"format": "anicraft"}` (also escaped, `\"format\":\"anicraft\"`, in test strings), the
  macOS document type's `<array><string>anicraft</string></array>`, the `"anicraft"` extension literals (file dialogs, drops, templates,
  recovery, `"anicraft.{}.tmp"`), `craft-anicraft-format` / `craft_anicraft_format`;
- the user file formats: themes (`"anicraft_theme": 1`), brush libraries (`anicraft-brushes`),
  swatches (`anicraft-swatches`), filter presets (`anicraft-filter-presets`) and saved commands
  (`anicraft-command`), so files made with AniCraft open in ADD Ani;
- the plug-in ABI: the wasm import module `"anicraft"` (`IMPORT_MODULE`, the SDK's
  `wasm_import_module`, the test modules' `(import "anicraft" …)`), its functions as text in
  messages and docs (`anicraft.call`, `anicraft.response`, `anicraft.open_file`,
  `anicraft.memory`, "module `anicraft`"), and the example plug-in ids `org.anicraft.*`;
- upstream's interface icon files `assets/icons/anicraft-*.svg` and their names in `src/icons.rs`;
- other storytold repositories (craft-fonts, craft-common-actions, craft-contrib) and links to
  numbered upstream issues;
- authorship: `AUTHORS.md`, ATTRIBUTION.md authors ("AniCraft contributors"), and test fixture
  paths of upstream's nightly launcher layout (`ArtCraftLauncher/nightly/profiles`); the Flatpak
  launcher path `xdg-data/ArtCraft/versions`.

## Not taken from upstream

- The ArtCraft brand: `docs/brand/`, the Discord, getartcraft.com, SonarCloud and "Crafting Apps"
  parts of the README.
- The engraved-rabbit app icon: `assets/app-icon/` is the ADD mark, rendered by `scripts/icons.sh`
  (rsvg-convert); the macOS DMG background and Finder layout are regenerated in the ADD colours
  (`packaging/macos/dmg/generate.py`). `assets/app-icon/trace.py` and `nightly-provenance.json`
  belonged to the rabbit and are gone.
- Upstream's workflows (`.github/workflows/*`, `.github/actionlint.yaml`), `.github/dependabot.yml`,
  the nightly-signing policy and Linux public key, their contract tests
  (`packaging/nightly-release-tests.py`; and in `packaging/nightly-launch-tests.py` the three lines
  that read the deleted `nightly-builds.yml`), `docs/nightly-release-preparation.md` and
  `sonar-project.properties`. CI is `.github/workflows/build.yml`.
- LICENSE-MIT, NOTICE, README.md, AGENTS.md's "This repository" section and ATTRIBUTION.md carry
  ADD's own text: merge upstream changes into them by hand.

## ADD's own additions

- `trc!("text box", "Width")` for the text box's width in Properties (`src/panels.rs`), so a
  translation can tell it from a stroke's width ("Width" elsewhere).
- Help › Report a Problem…, and the About window's credit line with "Report a problem" and "ADD Ani
  on GitHub" links (`src/menus.rs`, `src/app.rs`); the Windows version resource's CompanyName and
  LegalCopyright (`build.rs`); the update prompt's icon, accent and developer (`src/updates.rs`).

## Romanian and the catalogs

ADD Ani reads its interface catalogs from DanielPierre2023/craft-i18n at the commit in
`craft-i18n.rev` (branch `add-apps-e56d262`): `locales/ro/common.tsv` and `locales/ro/add-ani.tsv`
make the Romanian interface complete. New upstream strings need Romanian rows there, then a new
commit pinned in `craft-i18n.rev`: `scripts/i18n-extract.sh` with `CRAFT_I18N_DIR` and
`ADD_ANI_I18N_LOCALE=ro` lists what is missing.
