# Build and version

## Version
Current `0.1.0+1` (`mobile/pubspec.yaml`). Proposed first store release: **`1.0.0+1`** (or `+2` if versionCode 1 was ever uploaded). Not changed in the repo; the owner decides.

## Android build check (2026-12-23)
| Step | Result |
|---|---|
| Toolchain | Flutter 3.50.1, JDK 17 (`F:\dev\jdk17`), Android SDK (`F:\dev\android-sdk`: platforms 34–37, build-tools 36.0.0) |
| Path | built from an ASCII copy `C:\dev\hayat-mobile` (Gradle fails on the Arabic path) |
| Signing | `key.properties` was set aside **in the copy only**, because its keystore (`C:/Users/SHABANA/fayed-keys/fayed-upload.jks`) is missing. So this build is debug-signed and **not uploadable** |
| `flutter build appbundle --release` | **Build passes (2026-12-23), not uploadable.** `app-release.aab` 69.8 MB, version `0.1.0+1`, built from the ASCII copy `C:\dev\hayat-mobile` with `--dart-define-from-file=env/prod.json` in 2665 s, `exit=0`. `keytool -printcert` shows `CN=Android Debug`: signed with the **debug key** because the upload keystore is missing on this machine. Play Console rejects it. Rebuild after the owner provides the keystore and sets the version. Log: `C:\dev\hayat-build.log` |
| Firebase defines | missing in `env/prod.json`, so push is off in this build |

Earlier note in `mobile/README.md`: a release build (about 57.5 MB) succeeded on another machine from an ASCII path.

## iOS
BLOCKED: needs macOS with Xcode and an Apple Developer organisation account (`IOS-RELEASE.md`).

## Old artifacts
`release/fayed-release.aab` and `.apk` (gitignored) predate today's changes. **Do not upload them.**
