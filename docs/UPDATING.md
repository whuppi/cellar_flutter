# Updating cellar_flutter

Maintenance recipes. Architecture: [`ARCHITECTURE.md`](ARCHITECTURE.md).
The core's recipes: [`cellar/docs/UPDATING.md`](../cellar/docs/UPDATING.md).

---

## The pinned-behavior watchlist

| Pinned behavior | Where | Re-verify when |
|---|---|---|
| path_provider directory semantics: `getApplicationSupportDirectory` (persistent) vs `getApplicationCacheDirectory` (OS may evict on iOS/Android) | `flutter_roots_native.dart` — feeds `StorageRoots.support`/`.cache`, which the core's `osManaged` flag selects between | any path_provider bump |
| path_provider's API returns dart:io types (why the conditional import exists) | `flutter_roots.dart` switch | any path_provider major — if it ever goes dart:io-free, the web branch could unify |

## S1 — Add a parameter to openCellar

Mirror the core's `Cellar` default constructor exactly — openCellar is
a pass-through plus roots. New core constructor parameter → same
parameter here, forwarded. Test: the package test constructs with it.

## S2 — Bump the core

`cellar` is a hosted dependency; `pubspec.lock` certifies the exact
version CI ran against. When cellar releases, Dependabot opens the bump
PR — the matrix on that PR is the certification. The bump also updates
the version-tagged core doc links (README, SECURITY, docs/) — the
`core_link_pin` test fails the PR otherwise. To test against
UNRELEASED core changes, open a throwaway PR overriding the dep with a
git ref (`cellar: {git: {url: ../cellar.git, ref: dev}}`-style) — read
the verdict, close unmerged.

## S3 — Release

Same two-lane changelog model as the core (`CHANGELOG.pre.md` dev /
`CHANGELOG.md` stable). The packages version independently — the
pubspec's caret floor names the oldest core this release certifies,
and the lock names the exact one CI ran against. Release cellar first
when a change spans both; the bump PR (S2) precedes the release here.

---

## Flutter version pinning

`.fvmrc` in the repository root is the one place that names the Flutter
SDK. Nothing else hardcodes the version, and the example has no `.fvmrc`
of its own. The `shared` job of `upgrade-check.yml` opens the
`chore/flutter-sdk` PR when a new stable release appears, and the
`chore/lockfiles` PR refreshes `pubspec.lock` and `example/pubspec.lock`.
`example/test_support/pubspec.lock` is not tracked.

### Upgrading Flutter

The SDK PR changes only `.fvmrc`. A Flutter release can also need changes
in the project: code on a changed API, the Android build files, the iOS and
macOS setup. Make them on the same branch, in two passes that catch
different things.

1. **The migration guides: what changed.** Read the
   [breaking changes](https://docs.flutter.dev/release/breaking-changes)
   and the [release notes](https://docs.flutter.dev/release/release-notes)
   of every stable release between the old pin and the new one. For each
   change, search this repository for what it touches and apply its
   migration. Run the `dart fix` command a guide names, then
   `dart fix --apply` once more in the root, in `example/` and in
   `example/test_support/`. Pin any dependency that `dart fix` adds as
   `any` to the version that resolves.
2. **The app template: what a new app looks like.** The example is an app
   that people copy, so it matches the new version's app template. Create
   a fresh app in a scratch folder with the new SDK, give it the example's
   dependencies (a plugin can change what the template generates), and
   compare:

   ```sh
   fvm flutter create --org dev.cellar --project-name cellar_example \
     --platforms android,ios,macos,linux,windows,web <scratch>/app
   ```

   Diff `android/`, `ios/`, `macos/`, `linux/`, `windows/` and `web/`,
   plus `.metadata`, both `.gitignore` files and `analysis_options.yaml`,
   against `example/`. Copy the Xcode project files across whole. Never
   edit a `project.pbxproj` by hand, with one exception: a local build
   writes `DEVELOPMENT_TEAM`, the signing team of the developer's own Apple
   account, and that line is deleted. A fresh template has none, and CI
   builds for the simulator without signing.

   Decide each difference from the diff itself. A difference the app needs
   has a comment beside it, in its own file, that says why. Read that
   reason against the new version: keep the difference only when the new
   version still needs it, and update its comment. A difference with no
   comment and no reason is drift: take the template's version. A
   difference you keep or add gets its comment in the same change. Where a
   file format has no comments (JSON, an Xcode project), the reason goes in
   the nearest file that does and names the file it explains. The two
   `.gitignore` files are stamped, so a difference there is reported and
   never edited by hand.

Then run `fvm flutter analyze` in `example/`, `fvm flutter build <platform>
--config-only` for `apk`, `ios` and `macos`, `make verify-android` and
`make check`. Add `ready-to-test` to the PR and read every row of the Full
Test. Merge the upgrade whole, or keep it open: never half of it.

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Web build fails compiling path_provider (`dart:io` unavailable) | Something imported `flutter_roots_native.dart` directly | Only `flutter_roots.dart` (the conditional switch) may import the branch files; import that |
| `openCellar` throws `StateError` about roots on a real device | path_provider returned null paths (no platform implementation registered) | Run through a full Flutter app build — the plugin registrant only exists there, not in plain `dart` runs |
| Package tests can't fake path_provider | Fake set on the wrong seam | Set `PathProviderPlatform.instance` (the platform interface), as `test/open_cellar_test.dart` does |
