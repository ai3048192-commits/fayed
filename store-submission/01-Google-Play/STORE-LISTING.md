# Google Play — Store listing (Main store listing)

Default language: **Arabic (ar)**. Add translation: **English (United States) en-US**.
Limits checked by `_tools/check_lengths.mjs` against the official limits (title 30, short description 80, full description 4000).

| Field | AR | EN | Status |
|---|---|---|---|
| App name | حياة لغيرك | Life for Others | READY |
| Short description | `SHORT-DESCRIPTION.txt` | `SHORT-DESCRIPTION.txt` | READY |
| Full description | `APP-DESCRIPTION.txt` | `APP-DESCRIPTION.txt` | READY |
| App icon 512×512 | `GRAPHIC-ASSETS/app-icon-512.png` (24-bit PNG, 31 KB) | same | READY |
| Feature graphic 1024×500 | `GRAPHIC-ASSETS/feature-graphic-1024x500.png` (24-bit PNG, no alpha) | same (text is Arabic with the English name) | READY |
| Phone screenshots | `GRAPHIC-ASSETS/screenshots/ar/` (6 × 1080×1920) | `GRAPHIC-ASSETS/screenshots/en/` (6 × 1080×1920) | READY |
| Tablet screenshots | Optional. Not provided for Play | — | NOT APPLICABLE |
| Video | None | — | NOT APPLICABLE |

## Store settings
| Field | Value | Status |
|---|---|---|
| App or game | App | READY |
| Category | **Medical** (recommended: the core is medicine donation reviewed by pharmacists). The alternative is Health & Fitness | NEEDS OWNER INPUT (confirm) |
| Tags | see `KEYWORDS.txt` | NEEDS OWNER INPUT |
| Email | — | NEEDS OWNER INPUT |
| Phone | optional | NEEDS OWNER INPUT |
| Website | — (no domain yet) | NEEDS OWNER INPUT |
| Privacy policy URL | — must be a public web page (draft: `03-Shared/PRIVACY-POLICY.md`) | NEEDS OWNER INPUT |

## App content (Policy → App content)
| Section | Answer | File |
|---|---|---|
| Privacy policy | URL | `03-Shared/PRIVACY-POLICY.md` |
| Ads | **No, my app does not contain ads** | no ads SDK |
| App access | Restricted, with credentials | `APP-ACCESS.md` |
| Content rating | IARC | `CONTENT-RATING.md` |
| Target audience | 18+ | `CONTENT-RATING.md` |
| Data safety | | `DATA-SAFETY.md` |
| Government app | No | — |
| Financial features | None | — |
| **Health apps declaration** | **Required for every app.** Declare that the app offers health features: medication / prescription management, and connecting patients with pharmacies. Answer **not** a regulated Medical Device App unless your legal adviser says otherwise | `04-Compliance/GOOGLE-POLICY-CHECK.md` |
| News app | No | — |
| Account deletion | in-app path + web URL | `DATA-SAFETY.md` ⚠ |

## About the screenshots
These are the real app screens, rendered by Flutter from the app's own code (`mobile/test_store/`) with clearly sample data (sample pharmacy names, sample receipt code). No interface was drawn by hand and no feature was added. The caption above each screen describes a feature that exists in the app.
**Recommendation:** after testing on a real device, replace or add captures taken from the device.
