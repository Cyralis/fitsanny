# Releasing

Every push to `main` builds a signed APK and sends it to the Firebase testers. It creates no tag and no GitHub release.

## Manual release

1. On GitHub, open Actions, select **Release**, then **Run workflow** (leave "Use workflow from" on `main`).
2. Enter `version`, and optionally `ref` (default `main`), `track` (default `beta`) and `create_release` (default on).
3. The run tests the ref, builds `fitsanny-v<version>.apk`, sends it to the Firebase testers and, if `create_release` is on, creates the tag `v<version>` and a GitHub release with generated notes.
4. Update `version:` in `pubspec.yaml` on `main`, so later push builds carry the new version.

With the GitHub CLI: `gh workflow run release.yml -f version=0.3.0 -f track=stable`

## Tracks

- `beta`: the GitHub release is marked as a prerelease.
- `stable`: a normal GitHub release.

Both go to the same Firebase tester groups.

## Version rules

- `MAJOR.MINOR.PATCH`, for example `0.3.0`: no `v` prefix, suffix or leading zeros.
- The tag `v<version>` must not already exist. To fix a release, publish a new version.
- The Android build number is the workflow run number, so it always increases.
- Because of that, an older `ref` installs over a newer app. Do not release a ref with an older database schema than testers already have.

## Secrets

Repository secrets (Settings > Secrets and variables > Actions). Never commit the keystore or `key.properties`.

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | base64 of the upload keystore (.jks) |
| `ANDROID_KEY_ALIAS` | key alias inside the keystore |
| `ANDROID_KEY_PASSWORD` | key password (same as the store password for a PKCS12 keystore) |
| `ANDROID_STORE_PASSWORD` | keystore password |
| `GOOGLE_SERVICES_JSON_BASE64` | base64 of `android/app/google-services.json` |
| `FIREBASE_APP_ID` | Android app id, e.g. `1:1234567890:android:abc123` |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | service account JSON with the "Firebase App Distribution Admin" role |
| `FIREBASE_TESTER_GROUPS` | optional, comma-separated group aliases to notify |
