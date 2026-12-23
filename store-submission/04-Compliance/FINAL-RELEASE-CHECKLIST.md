# Final release checklist

| # | Item | Status |
|---|---|---|
| 1 | Code on Git (`origin/main`), no secrets | READY (see `docs/reports/HAYAT_GIT_RELEASE_REPORT.md`) |
| 2 | Database backup, verified by restore | READY (post-migration backup; `HAYAT_BACKUP_RECOVERY_REPORT.md`) |
| 3 | Migrations 100000–400000 on production | applied by the owner in the Supabase SQL Editor (2026-12-22 07:28 UTC, session 97148a47); verified read-only. READY |
| 4 | Migration 600000 (missing pages, account deletion) | written by another session. Deletion scope checked against the SQL and copied into Data safety and the privacy policy. Not applied to prod. NOT TESTED |
| 5 | DB tests (290 + 91 + 42 + 147), race test 11, replica probes 24 | READY |
| 6 | Flutter analyze + 51 tests | READY |
| 7 | Admin panel build | READY |
| 8 | **Account deletion works** (in-app + web URL) | **BLOCKED** |
| 9 | Real-device tests (Android, iPhone) | BLOCKED (no device) |
| 10 | Role-based UI tests with real logins | NOT TESTED |
| 11 | Push notifications end to end (FCM secrets, webhook, APNs) | NEEDS OWNER INPUT |
| 12 | SMS provider for OTP | NEEDS OWNER INPUT |
| 13 | Store texts AR/EN within limits | READY |
| 14 | Graphics (icons, feature graphic, 48 framed screenshots, 24 unframed) | READY |
| 15 | Data safety / App Privacy / manifest consistent | READY (2 owner decisions) |
| 16 | Privacy policy, terms, support, deletion pages published | NEEDS OWNER INPUT (drafts ready) |
| 17 | Apple organisation account (5.1.1(ix)) | NEEDS OWNER INPUT |
| 18 | Legal review: donated medicine redistribution in Egypt | NEEDS OWNER INPUT |
| 19 | Android release `.aab` signed with the upload key | see `05-Release/ANDROID-RELEASE.md` |
| 20 | iOS archive | BLOCKED (needs a Mac and an Apple account) |
| 21 | Version set to `1.0.0+1` | NEEDS OWNER INPUT |
