# Google Play — Data safety (answers ready to copy)

> Checked against the code on 2026-12-22. Every row has a source.
> **Status: NEEDS OWNER INPUT.** Two answers depend on the owner (marked ⚠). Have the whole form reviewed legally before submitting, because the app handles health data.

## Overview
| Question | Answer | Source |
|---|---|---|
| Does your app collect or share any of the required user data types? | **Yes** | see below |
| Is all user data collected by your app encrypted in transit? | **Yes** (HTTPS/TLS only: Supabase, Firebase, OpenStreetMap tiles) | `Env.supabaseUrl` must be `https://` (`env.dart`); the in-app Security page |
| Do you provide a way for users to request that their data is deleted? | ⚠ **Yes, once migration `20261222600000_missing_pages.sql` is applied to production** (not applied yet). The code exists: in-app immediate deletion (`delete_my_account('DELETE')`, see the section below). Still missing: the **public web URL** for deletion requests that Google requires | `security_screens.dart`, `user_repository.dart` `deleteAccount()`, `private.erase_account()` |
| Independent security review | No (not done; MASA is optional) | — |

## Data types
"Collected" = sent off the device. "Shared" = transferred to a third party other than a service provider processing data on the developer's behalf (Supabase, Firebase).

| Category → type | Collected | Shared | Optional? | Purposes | Source |
|---|---|---|---|---|---|
| Personal info → **Name** | Yes | No | Required | App functionality, Account management | `profiles.display_name`, `request_contacts.full_name` |
| Personal info → **Email address** | Yes | No | Optional (email sign-up; phone is the alternative) | Account management | `auth_repository.dart` (`signUp` with email) |
| Personal info → **Phone number** | Yes | No | Required (verified to request medicine) | Account management, App functionality, Fraud prevention | `signInWithOtp` / `verifyOTP` |
| Personal info → **Address** | Yes | No | Required for a medicine request | App functionality | `request_contacts.address` |
| Personal info → **Other info** (patient name and relation when requesting for someone else; professional licence number for doctors and pharmacists) | Yes | No | Required for those flows | App functionality, Fraud prevention | `request_contacts.patient_name`, `professionals.license_number` |
| Health and fitness → **Health info** (requested medicine, prescription, medical review notes) | Yes | ⚠ see note 1 | Required for a medicine request | App functionality | `requests`, bucket `prescriptions`, `request_notes` |
| Photos and videos → **Photos** (medicine box photos, prescription images, licence documents, optional profile photo) | Yes | No | Required for donation and request; profile photo optional | App functionality | buckets `donation-photos`, `prescriptions`, `licenses`, `avatars` |
| App activity → **App interactions** (security audit log of actions on requests and donations) | Yes | No | Required (automatic) | Fraud prevention, security, and compliance | `audit_logs` |
| App activity → **Other user-generated content** (feedback, reports, campaign text, appeal reasons) | Yes | No | Optional | App functionality | `feedback`, `reports`, `campaigns` |
| Device or other IDs → **Device or other IDs** (FCM push token) | Yes | No | Optional (notifications permission) | App functionality | `device_tokens`, `register_device_token` |

**Not collected:** precise and approximate location (location is used on the device only to sort nearby facilities, and is never sent; the governorate is chosen by the user), contacts, calendar, messages, files outside the app, web history, financial info, audio, and crash or analytics data (no analytics or crash SDK in `pubspec.yaml`).

**Note 1 (owner/legal decision):** the pharmacist or doctor at a partner facility sees the request and the prescription in order to fulfil it. Google does not count a transfer as "sharing" when the user initiates it and reasonably expects it, which is the case here (the user picks the facility). It also excludes service providers. If your legal adviser considers partner facilities to be third parties, mark Health info as **Shared** for "App functionality".

**Map tiles:** the map loads tiles from `tile.openstreetmap.org`, which sees the device's IP address and the map area viewed. No user data is sent. Mention it in the privacy policy.

## Data deletion section
Source: `private.erase_account()` in `supabase/migrations/20261222600000_missing_pages.sql` (checked 2026-12-23). **Valid only after that migration is applied to production.**

- **Delete account URL:** ⚠ REQUIRED FROM OWNER. No public web page exists yet. Google requires one outside the app (for example on the future Hostinger domain). A form that emails the admin is enough; the admin then erases the account from the panel page `/deletions`.
- **In-app path:** Account → «حذف الحساب» (also from the suspended-account screen). The user types the confirm word. The app deletes the user's files through the Storage API, then calls `delete_my_account('DELETE')`. Deletion is **immediate**, with no 30-day queue.
- **Deleted:**
  - Files: profile photo, prescription photos, donation photos, licence files.
  - Handover contact details (`request_contacts`: name, phone, address, patient), professional record (licence number), push tokens, notifications, waitlist, expiry reminders, feedback, handover-failure records.
  - Free text: request notes, info responses, appeal reasons, donation storage notes.
  - Sign-in: email replaced with `<id>@deleted.invalid`, phone and metadata cleared, password and tokens blanked, sessions, identities and MFA removed, account banned.
- **Anonymised and kept (no personal data):** the profile row (name becomes «حساب محذوف», governorate, preferences, facility and invite code cleared).
- **Cancelled:** open requests (reserved stock is released). Donations not yet accepted are withdrawn.
- **Kept:** request and donation rows without personal data (medicine and stock traceability), the security audit log, reports and ban records, and accepted or delivered donation history.
- **Retention period for kept records:** ⚠ REQUIRED FROM OWNER / legal (see `03-Shared/REQUIRED-FROM-OWNER.md` §Shared 6).
- **Form answer:** "Users can request that data be deleted" = **Yes**. Mark the data types above as deleted, except "App interactions" (audit log), which is kept for security and compliance.
- **Caveat:** if the database role cannot write `auth.users` in production, the panel warns and the sign-in record must be removed by hand in Supabase Auth. Check this once on production after the migration.
