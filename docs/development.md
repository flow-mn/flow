# Development

## Setup

Flutter comes from fvm (`.fvmrc` pins the `stable` channel; CI uses stable
too). Prefix Flutter commands with `fvm`.

```sh
fvm flutter pub get
fvm flutter run
```

Tests need the ObjectBox native library. Install it once with:

```sh
bash <(curl -s https://raw.githubusercontent.com/objectbox/objectbox-dart/v5.3.2/install.sh)
```

On macOS this leaves `lib/libobjectbox.dylib` (gitignored). Tests also create
`.objectbox_test*` directories in the repo root.

## Commands

| What | Command |
| --- | --- |
| Analyze | `fvm flutter analyze` |
| Test | `fvm flutter test` (CI runs this on every PR and on pushes to `develop`) |
| One test file | `fvm flutter test test/unit/budget_period_test.dart` |
| Code generation | `./regenerate_code.sh` (build_runner, then `dart format lib`) |
| Sort l10n files | `./reformat_l10n_files.sh` |
| Fill missing translations | `./translate_l10n_files.sh` (needs `OPENAI_API_KEY`) |

The shell scripts call `dart` from PATH, not `fvm dart`.

## Layout

- `lib/entity/`: ObjectBox entities. `lib/objectbox/objectbox-model.json` and
  `objectbox.g.dart` are generated from them; run `./regenerate_code.sh` after
  changing an entity and commit the model file (it holds the entity/property
  UIDs).
- `lib/services/`: singletons (`TransactionsService()`, `AccountsService()`,
  ...) that wrap ObjectBox and platform APIs.
- `lib/providers/`: `InheritedWidget` scopes that stream accounts, categories
  and tags from ObjectBox queries.
- `lib/routes/` + `lib/routes.dart`: screens and the `go_router` config.
- `lib/widgets/`: shared widgets.
- `lib/sync/`: backups (`export_v1/v2`, `import_v1/v2`, models in
  `sync/model/`), CSV/PDF export, CSV and Ivy Wallet import. Entity changes
  usually need matching changes in the v2 backup model and import.
- `lib/graceful_migrations.dart`: one-off data migrations, each guarded by a
  UUID flag in shared preferences.
- `lib/prefs/`, `lib/services/user_preferences.dart`: local and synced
  preferences.
- `lib/l10n/`: the JSON-based localization loader and supported languages.
- `lib/theme/`: hand-written color schemes (`color_themes/`) and text theme.
- `schemas/programmable-object.json`: the `flow-mn://` URI automation schema
  (see README).
- Home screen widgets: Android in
  `android/app/src/main/kotlin/mn/flow/flow/glance/`, iOS in
  `ios/Flow Widgets/`; the Dart side is `lib/services/home_widgets.dart` and
  the `*_sync.dart` widget services next to it.

## Conventions

From `analysis_options.yaml`: double quotes, `package:` imports only
(`always_use_package_imports`), no unawaited futures, typed public APIs.
Generated `*.g.dart` files are excluded from analysis.

Logging goes through `package:logging` (`Logger("Name")`).

## Localization

Strings live in `assets/l10n/*.json`, keyed by dot paths, with `en.json` as the
base. `test/l10n/json_integrity_test.dart` fails unless every locale file has
every base key in the same order. After adding keys to `en.json`, run
`./translate_l10n_files.sh` (fills missing keys with OpenAI, then sorts) or add
them by hand and run `./reformat_l10n_files.sh`. New languages also go in
`lib/l10n/supported_languages.dart`, `filenameToTargetLanguageMapping` in
`scripts/translate_missing.dart`, `CFBundleLocalizations` in
`ios/Runner/Info.plist`, and the README list.

## Contributing

PRs target `develop`. Changelog entries go under a `next` heading in
`CHANGELOG.md` until a release names the version. See `CONTRIBUTING.md`.
