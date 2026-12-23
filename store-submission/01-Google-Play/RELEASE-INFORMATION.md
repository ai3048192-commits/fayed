# Google Play — Release information

| Item | Value | Status |
|---|---|---|
| Package name | `app.fayed.fayed` (do not change: it is permanent once uploaded) | READY |
| versionName / versionCode | today `0.1.0` / `1` (`pubspec.yaml: version: 0.1.0+1`). **Proposed first store release: `1.0.0+1`.** If any build with versionCode 1 was ever uploaded to Play Console, use `1.0.0+2` | NEEDS OWNER INPUT |
| Format | Android App Bundle (`.aab`) | READY |
| targetSdk | 36 (Flutter default, `FlutterExtension.kt`). Meets "new apps and updates must target API 36" (Play Console Help 11926878) | READY |
| minSdk | 24 (Flutter default) | READY |
| compileSdk | 37 (`android/app/build.gradle.kts`) | READY |
| R8 / minify | enabled (`isMinifyEnabled = true`) | READY |
| Signing | upload key from `android/key.properties` (exists locally, excluded from git). Use **Play App Signing** | READY (owner keeps the key safe) |
| Track | Start with **Internal testing**, then Closed testing, then Production. ⚠ New personal developer accounts must run a closed test before production (the owner checks the Play Console requirement for their account type) | NEEDS OWNER INPUT |
| Countries | Egypt (the app lists Egyptian governorates only) | NEEDS OWNER INPUT (confirm) |
| Release notes | `RELEASE-NOTES.txt` (ar / en-US, ≤500) | READY |

Build commands and checks: `../05-Release/ANDROID-RELEASE.md`.
**`release/fayed-release.aab` (old) must not be uploaded:** it predates today's changes.
