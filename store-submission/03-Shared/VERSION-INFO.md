# Version and build information (from the project)

| Item | Value | Source |
|---|---|---|
| Current version | `0.1.0+1` | `mobile/pubspec.yaml` |
| Android versionName / versionCode | `0.1.0` / `1` (from pubspec) | `android/app/build.gradle.kts` (`flutter.versionName/Code`) |
| iOS CFBundleShortVersionString / CFBundleVersion | `0.1.0` / `1` (from pubspec) | `ios/Runner/Info.plist` (`$(FLUTTER_BUILD_NAME)`) |
| Android package | `app.fayed.fayed` | `build.gradle.kts` (`applicationId`, `namespace`) |
| iOS bundle ID | `app.fayed.fayed` | `project.pbxproj` |
| minSdk / targetSdk / compileSdk | 24 / 36 / 37 | Flutter 3.50.1 `FlutterExtension.kt`; `build.gradle.kts` |
| Minimum iOS | 15.0 | `project.pbxproj` |
| iOS devices | iPhone and iPad (`1,2`) | `project.pbxproj` |
| Flutter / Dart | Flutter 3.50.1 stable; Dart SDK `^3.14.0` | `flutter --version`; pubspec |
| Android signing | release key from `android/key.properties` (local, gitignored); falls back to debug when missing | `build.gradle.kts` |
| R8 | on | `build.gradle.kts` |
| Production backend | Supabase project `dqpevxfjhsmaiyxvfdxj` (URL and key passed with `--dart-define`; never in git) | `lib/core/config/env.dart` |

## Proposed next version
**`1.0.0+1`**, the first public store release. Use **`1.0.0+2`** if versionCode 1 was ever uploaded to Play Console (versionCode must always increase).
The package name, bundle ID and signing are unchanged; changing them needs the owner's approval.
