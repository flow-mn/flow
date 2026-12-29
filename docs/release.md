# Releasing

## Branches and CI

- `develop` is the working branch. `.github/workflows/test.yaml` runs
  `flutter test` on every PR and on pushes to `develop`.
- Pushes to `internal`, `beta` or `stable` build and upload store builds:
  `deploy-android-build.yaml` (Play Store app bundle, plus an APK artifact on
  `internal`) and `deploy-ios-builds.yaml` (IPA via codemagic-cli-tools). Never
  push the same build number to two of these branches, or push them at once: the
  second upload of a build number fails.
- Publishing a GitHub release runs `build-fat-apk-android-beta.yaml`, which
  builds the fat APK and attaches it to the release.

## Version and build number

`pubspec.yaml` `version` is `X.Y.Z+N`, where `N` is a running counter
(e.g. `0.27.0+366`). It is not derived from the version number. Bump `N` for
every store upload.

## Beta release

1. Bump the version on `develop` and finish `CHANGELOG.md` (rename `next` to
   the version).
2. Open a PR `develop → beta` titled `RC for X.Y.Z`, merged with a merge
   commit.
3. Cut a GitHub release tagged `X.Y.Z` on the beta merge commit, with
   `RELEASE_TEMPLATE.md` as the body (`{{changelog}}`, `{{version}}`). The
   release triggers the fat APK build.

## Writing style

Commit messages are short and lowercase. App Store "What's New" text is
shorter and less technical than the changelog. Changelog entries follow the
existing `CHANGELOG.md` style (Features / Changes / Fixes, with PR links and
credit for outside contributors).
