# Flow

Free, open-source, offline-first expense tracker in Flutter (Android, iOS,
macOS, Linux). Data is stored locally in ObjectBox. Repo: `flow-mn/flow`.

## Commands

Flutter comes from fvm (`.fvmrc`: stable), so prefix with `fvm`.

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test             # needs the ObjectBox native lib, see docs/development.md
./regenerate_code.sh         # build_runner + dart format lib, after entity/JSON model changes
./reformat_l10n_files.sh     # sort assets/l10n/*.json
./translate_l10n_files.sh    # fill missing translations via OpenAI (OPENAI_API_KEY), then sort
```

## Rules

- Work on `develop`; PRs target `develop`. Pushes to `internal`, `beta` and
  `stable` trigger store uploads, so never push to them unless asked
  (`docs/release.md`).
- After changing an ObjectBox entity, run `./regenerate_code.sh` and commit
  `lib/objectbox/objectbox-model.json`. Check the v2 backup model and import
  in `lib/sync/` too.
- Every `assets/l10n/*.json` must have all `en.json` keys in the same order, or
  `test/l10n/json_integrity_test.dart` fails.
- Double quotes and `package:` imports only (`analysis_options.yaml`).
- Add user-facing changes to `CHANGELOG.md` under `next`.

## Docs

- `docs/development.md`: read when setting up, finding your way around `lib/`,
  or touching entities, backups, l10n or home screen widgets.
- `docs/release.md`: read before bumping the version or touching release
  branches and CI.
- `docs/flutter-ai-rules.md`: the generic Flutter team AI rules template that
  used to be this file; general advice only, the code wins where they differ.
- `docs/todo.md`: open to-dos.
- `CONTRIBUTING.md`: outside contributor rules (reach out first, translations).
