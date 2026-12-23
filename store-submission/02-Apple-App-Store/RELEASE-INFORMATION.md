# App Store Connect — Release information

| Item | Value | Status |
|---|---|---|
| Bundle ID | `app.fayed.fayed` (do not change: it ties the app to its App ID) | READY |
| Version / Build | today `0.1.0` (`1`) from `pubspec.yaml`. Proposed `1.0.0` (`1`) | NEEDS OWNER INPUT |
| Minimum iOS | 15.0 (`IPHONEOS_DEPLOYMENT_TARGET`) | READY |
| Devices | iPhone + iPad (`TARGETED_DEVICE_FAMILY = "1,2"`). iPad layout checked in the rendered screenshots, and the stat-tile layout on iPad was fixed today | ⚠ owner decision: keep iPad, or iPhone only |
| Signing | Apple Developer account + Distribution certificate + App Store provisioning profile | BLOCKED (no account or Mac here) |
| Push | Push Notifications capability + `aps-environment` entitlement + APNs key uploaded to Firebase | BLOCKED |
| Privacy manifest | `ios/Runner/PrivacyInfo.xcprivacy` (must be added to the Runner target) | READY (file), action in Xcode |
| Build | Xcode Archive on a Mac → upload to App Store Connect → TestFlight | BLOCKED (Windows) |
| Release type | Manual release after approval (recommended for the first version) | NEEDS OWNER INPUT |

**Legal-entity rule:** Guideline 5.1.1(ix) says apps in highly regulated fields such as healthcare "should be submitted by a legal entity that provides the services, and not by an individual developer". ⚠ Use an Apple Developer account **of an organisation** (D-U-N-S number required), not an individual account. This is the most likely reason for rejection if ignored.

Steps: `../05-Release/IOS-RELEASE.md`.
