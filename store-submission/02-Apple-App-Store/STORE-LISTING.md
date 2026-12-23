# App Store Connect — Listing

Primary language: **Arabic**. Add localization: **English (U.S.)**.
Limits checked by `_tools/check_lengths.mjs`: name 30, subtitle 30, promotional text 170, description 4000, keywords 100 bytes.

| Field | File | Status |
|---|---|---|
| Name | `APP-NAME.txt` | READY. Check availability: the name must be unique on the App Store |
| Subtitle | `SUBTITLE.txt` | READY |
| Promotional text | `PROMOTIONAL-TEXT.txt` | READY |
| Description | `DESCRIPTION.txt` | READY |
| Keywords | `KEYWORDS.txt` | READY |
| What's New | `RELEASE-NOTES.txt` (not shown for the first version) | READY |
| App icon | `GRAPHIC-ASSETS/app-icon/app-icon-1024.png` (1024×1024, no alpha). Xcode takes the icon from `AppIcon.appiconset`, which has the same design | READY |
| iPhone 6.9" screenshots | `GRAPHIC-ASSETS/iphone-screenshots/6.9-inch-1320x2868/{ar,en}` (6 each) | READY |
| iPhone 6.5" screenshots | `GRAPHIC-ASSETS/iphone-screenshots/6.5-inch-1284x2778/{ar,en}` (6 each) | READY (optional once 6.9" exists) |
| iPad 13" screenshots | `GRAPHIC-ASSETS/ipad-screenshots/13-inch-2048x2732/{ar,en}` (6 each). **Required because the app declares iPad support** (`TARGETED_DEVICE_FAMILY = "1,2"`) | READY. ⚠ Or make the app iPhone-only (owner decision) |
| Primary category | **Medical** (recommended) | NEEDS OWNER INPUT |
| Secondary category | **Lifestyle** (optional) | NEEDS OWNER INPUT |
| Support URL | — | NEEDS OWNER INPUT |
| Marketing URL | optional | NEEDS OWNER INPUT |
| Privacy Policy URL | — (draft `03-Shared/PRIVACY-POLICY.md`) | NEEDS OWNER INPUT |
| Copyright | `2026 <legal owner name>` | NEEDS OWNER INPUT |
| Price | Free | READY |
| Availability | Egypt (recommended) | NEEDS OWNER INPUT |

Screenshots: real app screens with sample data. See `../01-Google-Play/STORE-LISTING.md` §About the screenshots.
