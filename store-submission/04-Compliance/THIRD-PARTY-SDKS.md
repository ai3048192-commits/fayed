# Third-party SDKs and services (from `mobile/pubspec.yaml`)

| Package | Purpose | Data it sends off the device | Store impact |
|---|---|---|---|
| `supabase_flutter` | backend: auth, database, storage, realtime | all app data, to the project's Supabase servers (HTTPS) | service provider (not "sharing") |
| `firebase_core`, `firebase_messaging` | push notifications | FCM token; Firebase SDK device data needed for delivery | service provider; ships its own privacy manifest |
| `flutter_local_notifications` | shows notifications | none | — |
| `flutter_map` | map UI | tile requests to `tile.openstreetmap.org` (IP address, area) | mention in the privacy policy; follows the OSM tile policy (`userAgentPackageName` is set, and the attribution is shown) |
| `geolocator` | approximate location on the device | none | location not collected |
| `image_picker` | camera / gallery photos | none by itself (photos are uploaded by the app to Supabase) | — |
| `mobile_scanner` | QR scanning (on device) | none | uses on-device ML Kit / Vision. No data sent by the app |
| `qr_flutter` | draws the QR receipt | none | — |
| `share_plus` | invite sharing via the system sheet | only what the user chooses to share | — |
| `url_launcher` | opens external links (maps directions, phone, web) | none | — |
| `connectivity_plus` | online/offline banner | none | — |
| `shared_preferences` | local settings | none | UserDefaults "required reason" (declared CA92.1) |
| `crypto`, `uuid`, `intl`, `go_router`, `flutter_riverpod`, `lucide_icons_flutter`, `material_ui`, `cupertino_ui` | utilities / UI | none | — |

**Not present:** ads SDKs, analytics (Firebase Analytics, etc.), crash reporting, social login, payment SDKs, tracking.
