# Permissions analysis

| Permission | Platform | Where declared | Used by | When asked | Needed? |
|---|---|---|---|---|---|
| INTERNET | Android | `AndroidManifest.xml` | Supabase, Firebase, map tiles | never (normal) | Yes |
| CAMERA | Android | `AndroidManifest.xml` | `mobile_scanner` (pharmacist scans the QR); `image_picker` camera (medicine, prescription and avatar photos) | at use | Yes |
| ACCESS_COARSE_LOCATION | Android | `AndroidManifest.xml` | `geolocator` in `locations_screen.dart` ("near me" sorting). Approximate only; **never sent to the server** | at use, on the locations screen | Yes (optional for the user) |
| POST_NOTIFICATIONS | Android 13+ | `AndroidManifest.xml` | `firebase_messaging` / `flutter_local_notifications` | `messaging.requestPermission()` | Yes |
| VIBRATE | Android | `AndroidManifest.xml` | notifications | never (normal) | Yes |
| NSCameraUsageDescription | iOS | `Info.plist` | camera photos and QR | at use | Yes. **Text corrected today** (it mentioned QR only) |
| NSPhotoLibraryUsageDescription | iOS | `Info.plist` | gallery pick (`ImageSource.gallery`) | at use | **Added today** (was missing) |
| NSLocationWhenInUseUsageDescription | iOS | `Info.plist` | nearest facility | at use | Yes |
| Push (APNs) | iOS | entitlement `aps-environment` (**missing**, added in Xcode with the Push capability) | FCM on iOS | system prompt | Yes, to be added |

**Not requested** (good for review): background location, fine location, contacts, storage/media (image_picker uses the system photo picker), phone state, SMS read (OTP is typed by the user), microphone, Bluetooth, exact alarms, `QUERY_ALL_PACKAGES`.

Plugins may merge extra entries into the final manifest. Check after building:
`bundletool dump manifest --bundle app-release.aab` (see `05-Release/ANDROID-RELEASE.md`).
