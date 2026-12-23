# Google Play policy check

Reviewed 2026-12-22 against official Google pages only:
- Graphic assets and screenshots: https://support.google.com/googleplay/android-developer/answer/9866151
- Metadata limits: https://support.google.com/googleplay/android-developer/answer/13393723
- Target API level: https://support.google.com/googleplay/android-developer/answer/11926878
- Account deletion: https://support.google.com/googleplay/android-developer/answer/13327111
- Health apps declaration: https://support.google.com/googleplay/android-developer/answer/14738291 and https://support.google.com/googleplay/android-developer/answer/13996367

| Requirement | Official rule | App | Status |
|---|---|---|---|
| Title / short / full description | 30 / 80 / 4000 | 10–15 / 63–71 / 1547–2045 | READY |
| App icon | 512×512 32-bit PNG, ≤1024 KB | 512×512 PNG, 31 KB | READY |
| Feature graphic | 1024×500, JPEG or 24-bit PNG, no alpha | 1024×500 24-bit PNG | READY |
| Phone screenshots | 2–8, PNG/JPEG ≤8 MB, sides 320–3840, long side ≤2.3× short side; promotion needs ≥4 at ≥1080 px, 9:16 | 6 per language, 1080×1920, ≤420 KB | READY |
| Target API | API 36 for new apps and updates from Aug 31, 2026 | targetSdk 36 | READY |
| Account deletion | in-app path **and** a web link; Data safety deletion questions | in-app deletion built (migration 600000, not applied to prod); no web link yet | **BLOCKED** until applied, tested and a web URL exists |
| Health apps declaration | required for all apps, in App content | answers proposed in `STORE-LISTING.md` | NEEDS OWNER INPUT |
| Data safety | must match the app | `DATA-SAFETY.md` matches the code | NEEDS OWNER INPUT (2 decisions) |
| Privacy policy | public URL, consistent with the app | draft only | NEEDS OWNER INPUT |
| Metadata policy | no misleading claims, no keyword stuffing | removed the unverified "non-profit" claim; no keyword list in the description | READY |
| Screenshots show the real app | — | real screens rendered from the app code, with sample data | READY |
| Medicine / pharmacy content | Google restricts the **sale** of prescription drugs | the app does not sell, has no payments, and dispensing is by a licensed pharmacist | ⚠ legal review (`REQUIRED-FROM-OWNER.md` #3) |
| Sensitive permissions | justified, asked at use | `PERMISSIONS-ANALYSIS.md` | READY |
