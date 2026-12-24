# Flutter SDK upgrade and material_ui migration plan (FIT-7)

This is a plan only. No code has changed. Counts were taken with grep at commit `fd86977`;
re-count before starting.

## Current state

- `.github/workflows/release.yml` pins `flutter-version: "3.44.0"` in both jobs (`test` and `release`).
- The local SDK also reports Flutter 3.44.0 (Dart 3.12.0).
- `pubspec.yaml` asks for Dart `^3.9.2`.
- With the channel unpinned, CI reported 68 issues on a newer stable release (from the ticket;
  not reproduced here).

`package:flutter/material.dart` imports:

| Folder | Imports | Files |
|--------|---------|-------|
| `lib/` | 30 | 30 |
| `test/` | 6 | 6 |
| Total | 36 | 36 |

There are no direct `package:flutter/cupertino.dart` imports.

Localization references (matching lines):

| Text | `lib/` | `test/` |
|------|--------|---------|
| `package:flutter_localizations/` imports | 2 | 3 |
| `GlobalMaterialLocalizations` | 3 | 4 |
| `GlobalCupertinoLocalizations` | 3 | 4 |

- In `lib/`, the two files are `lib/app.dart` and the generated
  `lib/l10n/app_localizations.dart`. One of each set of three lines is a doc comment.
- In `test/`, the three files are `goal_progress_chart_test.dart`, `logger_details_test.dart`
  and `training_form_test.dart`.
- `router_test.dart`, `form_stepper_test.dart` and `logger_details_test.dart` also use the
  generated `AppLocalizations.localizationsDelegates` list (8 places), which contains the
  old delegates.

## What the deprecation means for this app

Newer Flutter releases move Material out of the SDK into the `material_ui` package. The old
imports and the old `GlobalMaterialLocalizations` / `GlobalCupertinoLocalizations` classes
are flagged as deprecated.

- The app keeps building on 3.44.0. Nothing is urgent while the pin stays.
- After a bump, `flutter analyze` reports these deprecations. The CI `test` job runs analyze,
  so releases would be blocked until they are fixed.

Checked on 2026-12-24 against pub.dev and the `material_ui` 1.14.0 README:

- `material_ui` 1.14.0 needs Flutter `>=3.47.0` and Dart `^3.13.0`. It cannot be added
  before the SDK bump.
- It depends on `cupertino_ui`. The README says to use the new localization classes from
  `material_ui` and `cupertino_ui`, and offers `GlobalMaterialLocalizations.delegates`
  to cover Flutter, Material and Cupertino strings.
- The README gives an automated fix: `dart fix --apply --code=migrate_design_widgets`.
- For dependencies still on the old library, it offers `MaterialUiCompatibilityBridge`,
  used in `MaterialApp.builder` to share the theme and Material localizations.

## Upgrade steps

1. Wait for FIT-6 (Android tooling) and FIT-15 (Flutter version set in one place).
2. Choose a Flutter version, 3.47.0 or later, and install it locally.
3. Bump the pin in the one place FIT-15 provides. Raise the Dart constraint in
   `pubspec.yaml` to at least `^3.13.0`.
4. Run `flutter pub get`, then `flutter analyze --no-pub`. Record the issue list.
5. Run `dart fix --dry-run`, review it, then apply the migration fix above. Check that
   `material_ui` is in `pubspec.yaml`, and review the `pubspec.lock` diff.
6. Fix what remains, file by file:
   - `lib/app.dart`: replace the delegate list, keeping `AppLocalizations.delegate`. Add
     `cupertino_ui` to `pubspec.yaml` if the app imports it directly.
   - Tests that build their own delegate list, or use
     `AppLocalizations.localizationsDelegates`: use the new delegates.
   - `lib/l10n/app_localizations.dart` is generated. Do not edit it. Run `flutter gen-l10n`
     and check what it emits.
   - Add the compatibility bridge in `lib/app.dart` if a dependency needs it.
7. Run `dart format` on changed files, then analyze again.
8. Run `flutter test --no-pub`.
9. Build the APK with `flutter build apk --release --no-pub`.
10. Install it over an existing install and check the main screens, forms, date display in
    all three languages (en, de, it), and that existing data and backups are intact.

## Risks

- **Widget behaviour:** the package versions separately from the SDK, so layout, theming or
  defaults may differ. Check `lib/theme.dart` and the screens by eye.
- **Mixed libraries:** old and new types share names but are different classes. Missing
  theme or "no MaterialLocalizations" errors can appear at run time even if analyze passes.
- **Plugin compatibility:** in the locked versions, `flutter_form_builder` 10.2.0,
  `form_builder_validators` 11.2.0 and `go_router` 17.0.0 still import the old
  Material or Cupertino libraries. `flutter_form_builder` is the main concern because its
  widgets are used in the app's forms. Newer releases or the bridge may be needed.
- **Generated localizations:** the 3.44.0 generator output uses the old delegates.
- **Test failures:** tests that pump `MaterialApp` must move together with the code they test.
- **Formatting:** raising the Dart language version may change `dart format` output.

## Order of work

1. FIT-6 and FIT-15.
2. One branch: SDK bump, Dart constraint, dependency updates the new SDK requires.
3. Same branch: `material_ui` migration and localization delegates, then tests.
4. APK build and device check, then merge. A merge to `main` publishes a release.

## Not verified

- The 68 issues, and their breakdown. No newer SDK was installed or run.
- Which Flutter version first shows the deprecations, and when the old libraries are removed.
- That the `dart fix` command and compatibility bridge work for this app.
- What `flutter gen-l10n` emits on a newer SDK.
- Whether newer versions of the three dependencies above support `material_ui`.
- The scope of FIT-6 and FIT-15 beyond what is stated here.
