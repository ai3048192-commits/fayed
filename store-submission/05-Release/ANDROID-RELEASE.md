# Android release

## Blockers
1. **Upload keystore missing on this machine.** `android/key.properties` points to `C:/Users/SHABANA/fayed-keys/fayed-upload.jks`, which is on another Windows profile or machine. No `.jks` exists here.
   - If the app was **already uploaded** to Play Console, you must sign with that same upload key. Copy it to this machine (never into git) and fix `storeFile`. If it is lost, request an upload key reset in Play Console (only possible with Play App Signing).
   - If the app was **never uploaded**, you may create a new upload key. ⚠ That is a signing change and needs the owner's decision. Command (run it yourself; keep the passwords off git):
     `keytool -genkey -v -keystore <path>\hayat-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. **Firebase values are missing from `env/prod.json`** (only `SUPABASE_URL` and `SUPABASE_ANON_KEY`). Without `FIREBASE_*` defines, push notifications are off in the build (`push.dart` → `_options` is null). Add the Firebase Android and iOS app values from your Firebase project.

## Build (from an ASCII path: Gradle/Java fail on `مشاريع كامله`)
```powershell
robocopy "F:\مشاريع كامله\fayed\mobile" C:\dev\hayat-mobile /MIR /XD build .dart_tool test_store
cd C:\dev\hayat-mobile
flutter pub get
flutter build appbundle --release --build-name 1.0.0 --build-number 1 --dart-define-from-file=env/prod.json
# output: build\app\outputs\bundle\release\app-release.aab
```
Also update `appVersion` in `lib/features/account/account_screens.dart` (see mobile/README.md), or set the version in `pubspec.yaml` and drop the `--build-*` flags.

## Checks before uploading
- Signed with the upload key, not debug: `jarsigner -verify -verbose -certs app-release.aab` must show your upload certificate, **not** `CN=Android Debug`.
- Merged manifest permissions: `bundletool dump manifest --bundle app-release.aab`. Expect only INTERNET, CAMERA, ACCESS_COARSE_LOCATION, POST_NOTIFICATIONS, VIBRATE, plus plugin internals such as WAKE_LOCK and RECEIVE_BOOT_COMPLETED from notifications. Explain anything unexpected in `04-Compliance/PERMISSIONS-ANALYSIS.md`.
- `debuggable` false (release default), R8 on.
- Install the release build on a real phone and go through `docs/reports/HAYAT_REAL_DEVICE_TEST_REPORT.md`.
- Upload to **Internal testing** first.

## Build check done today
See `BUILD-AND-VERSION.md` (debug-signed release build, to prove it compiles; **not uploadable**).
