# Agent instructions

## Project map

- Flutter/Dart personal workout tracker. `lib/main.dart` initializes permissions and SQLite; `lib/router.dart` defines navigation.
- `lib/bloc/` holds Cubits and database migrations; `lib/repositories/` owns SQLite queries; `lib/model/` holds persisted entities; `lib/pages/` and `lib/components/` implement UI.
- Localization source files are `lib/l10n/*.arb`; generation is configured by `l10n.yaml` and `flutter: generate: true`.
- Tests are under `test/`. Use the existing Cubit/repository and widget-test patterns (`bloc_test`, `mocktail`, `sqflite_common_ffi`).

## Change rules

- Trace the affected UI → Cubit → repository → database path and its callers before changing behavior. Keep the patch focused and follow neighboring patterns; do not add a dependency for a small local need.
- Treat SQLite records and backup/restore as user data. Never reset or discard a user's database to make a test pass. For schema changes, preserve old data, update the database version and upgrade/restore compatibility paths, and add a regression test.
- Await backup work before reporting a successful write; do not replace the only good backup until a new copy is complete.
- Edit `.arb` sources, not generated localization output; run `flutter gen-l10n` after changing translations.
- Do not commit local signing keys or credentials. `make download-db` overwrites `assets/fitsanny.db` with a database pulled from a connected Android device; do not run it unless the task explicitly requires that operation.
- Do not upgrade dependencies unless the task needs it. If dependencies change, review both `pubspec.yaml` and `pubspec.lock` in the diff.

## Verification

- Format changed Dart files: `dart format <changed-files>`.
- Check Dart code: `flutter analyze --no-pub`.
- Run the relevant test first, then the full suite for behavior changes: `flutter test --no-pub test/<relevant_test>.dart` and `flutter test --no-pub`.
- Run a platform build only when the change touches that platform. For documentation-only changes, no app tests are needed.
- Review `git diff --check` and the final diff. Report checks that could not run; do not claim unrun checks passed.

## Agent efficiency

- Search for the target symbol and its callers, then read only the relevant files and test/config paths. Avoid generated files, build output, and unrelated platform folders unless the task reaches them.
- Add a focused regression test for a reproduced bug or risky data behavior; avoid broad test scaffolding for unrelated code.
- Use a subagent only for substantial, independent work that benefits from context isolation or parallelism. Keep its task narrow and bring back a short result; do not delegate routine edits or spawn agents by default.
