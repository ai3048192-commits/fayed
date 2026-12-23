# iOS release (needs a Mac with Xcode + an Apple Developer **organisation** account)

**Status: BLOCKED here.** This machine runs Windows; iOS cannot be built or archived on it. Nothing below was run.

## One-time setup in Xcode (`mobile/ios/Runner.xcworkspace`)
1. **Signing & Capabilities** → Team = your organisation team; Bundle Identifier `app.fayed.fayed` (unchanged).
2. **+ Capability → Push Notifications** (creates `Runner.entitlements` with `aps-environment`). Optionally **Background Modes → Remote notifications**.
3. **Add `Runner/PrivacyInfo.xcprivacy` to the Runner target** (File → Add Files to "Runner…", target Runner checked). It already exists in the folder; it must be in the target to be bundled.
4. Upload an **APNs auth key (.p8)** to Firebase → Project settings → Cloud Messaging → Apple app.
5. Fill in the `FIREBASE_IOS_*` defines in your local `env/prod.json`.
6. Decide on iPad: keep `TARGETED_DEVICE_FAMILY = 1,2` (iPad screenshots are ready), or set it to `1` for iPhone only.
7. Optional: add `ITSAppUsesNonExemptEncryption = NO` to `Info.plist` after confirming that the encryption is exempt (`02-Apple-App-Store/REVIEW-INFORMATION.md`).

## Build
```bash
cd mobile
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release --build-name 1.0.0 --build-number 1 --dart-define-from-file=env/prod.json
# then upload build/ios/ipa/*.ipa with Transporter, or Xcode → Organizer → Distribute
```
(Move the repo to an ASCII path on the Mac too.)

## Before submitting
- TestFlight on a real iPhone: login, OTP, camera, photo library, QR, location, push (`HAYAT_REAL_DEVICE_TEST_REPORT.md`).
- Xcode → Product → Archive → "Generate Privacy Report": check it matches `02-Apple-App-Store/APP-PRIVACY.md`.
- In-app account deletion must work (Guideline 5.1.1(v)).

Never commit certificates, `.p8`, `.p12` or provisioning profiles. `.gitignore` already excludes `*.p12`, `*.p8`, `*.pem` and `*.key`.
