# Apple App Review check

Reviewed 2026-12-22 against official Apple pages:
- App Review Guidelines (page states "Last updated: October 16, 2026"): https://developer.apple.com/app-store/review/guidelines/
- Screenshot specifications: https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications
- Platform version information (field limits): https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information
- Privacy manifest docs (page did not load for the automated check; verify in Xcode): https://developer.apple.com/documentation/bundleresources/privacy-manifest-files

| Guideline / requirement | App | Status |
|---|---|---|
| 2.3.7 name ≤30; subtitle ≤30; promotional text 170; description 4000; keywords 100 bytes | all within limits (`_tools/check_lengths.mjs`) | READY |
| Screenshots: 6.9" (1320×2868 accepted), iPad 13" (2048×2732) required when the app runs on iPad; 1–10 per size; no alpha | 6.9" and 6.5" iPhone + 13" iPad, 6 each per language, 24-bit PNG | READY |
| App icon without transparency | 1024×1024, no alpha | READY |
| 5.1.1(v) account deletion **within the app** | built (immediate, `delete_my_account`), migration 600000 not applied to prod | **BLOCKED** until applied and tested on prod |
| 5.1.1(ix) regulated field (healthcare) → submit as a legal entity | owner account type unknown | **NEEDS OWNER INPUT** (organisation account) |
| 1.4.1 medical apps reviewed with greater scrutiny | no diagnosis, no dosage, clear disclaimer ("not medical advice"), pharmacist dispensing only | READY (wording); ⚠ legal review of donated-medicine redistribution |
| 5.1.1 privacy policy link in the app and the listing | in-app page exists; public URL missing | NEEDS OWNER INPUT |
| 5.1.2 data use; App Privacy label accurate | `APP-PRIVACY.md` = code = `PrivacyInfo.xcprivacy` | READY |
| ATT | no tracking, so no prompt | NOT APPLICABLE |
| Permission strings specific and accurate | camera fixed, photo library added | READY |
| Privacy manifest | `PrivacyInfo.xcprivacy` created; must be added to the Runner target | READY (file) / action in Xcode |
| 2.1 app completeness, demo account | needs reviewer accounts | NEEDS OWNER INPUT |
| 4.2 minimum functionality | full native app, not a web wrapper | READY |
| Sign in with Apple (4.8) | not required: the app has no third-party social login (email + phone only) | NOT APPLICABLE |
| Export compliance | HTTPS only → exempt (owner confirms) | NEEDS OWNER INPUT |
