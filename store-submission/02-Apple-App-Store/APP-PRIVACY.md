# App Store Connect — App Privacy ("nutrition label")

> Matches the code and `mobile/ios/Runner/PrivacyInfo.xcprivacy`. ⚠ Legal review recommended (health data).

**Do you or your third-party partners collect data from this app?** Yes.
**Tracking:** **No.** No data is used to track users across other companies' apps or websites, there is no ad SDK and no data broker. So no App Tracking Transparency prompt is needed.

## Data Linked to You (all for "App Functionality"; none used for tracking)
| Apple category → type | Purpose(s) | Source |
|---|---|---|
| Contact Info → **Name** | App Functionality | `profiles.display_name`, `request_contacts.full_name` |
| Contact Info → **Email Address** | App Functionality (account) | email sign-up |
| Contact Info → **Phone Number** | App Functionality | OTP verification |
| Contact Info → **Physical Address** | App Functionality | `request_contacts.address` |
| Health & Fitness → **Health** | App Functionality | requests, prescriptions, review notes |
| User Content → **Photos or Videos** | App Functionality | medicine and prescription photos, licences, avatar |
| User Content → **Other User Content** | App Functionality | feedback, reports, campaigns |
| Identifiers → **User ID** | App Functionality | Supabase user id |
| Identifiers → **Device ID** | App Functionality | FCM push token |
| Other Data → **Other Data Types** (professional licence number; patient name and relation) | App Functionality | `professionals`, `request_contacts` |

## Not collected
Location (used on the device only, never sent), Contacts, Browsing History, Search History (searches run against the server but are not stored for the user; declare "not collected"), Financial Info, Purchases, Usage Data, Diagnostics (no analytics or crash SDK), Sensitive Info beyond health.

## Consistency checks
- `PrivacyInfo.xcprivacy` declares exactly these 10 types (Name, EmailAddress, PhoneNumber, PhysicalAddress, HealthInfo, PhotosorVideos, OtherUserContent, UserID, DeviceID, OtherDataTypes), all linked, none for tracking, purpose App Functionality. If this form changes, change the manifest too. The manifest still has to be **added to the Runner target in Xcode** (`../05-Release/IOS-RELEASE.md`).
- Account deletion: Guideline 5.1.1(v) requires it **in the app**. See `APPLE-REVIEW-CHECK.md`. It is built (Account → «حذف الحساب», immediate, through `delete_my_account`), but works **only after migration `20261222600000_missing_pages.sql` is applied to production**. What is deleted and kept is listed in `../01-Google-Play/DATA-SAFETY.md` §Data deletion. Do not submit for review before checking it on production with a test account.
