# Data collection and sharing inventory

| Data | Table / bucket | Who can read it (RLS, tested) | Leaves to | Retention today |
|---|---|---|---|---|
| Name, governorate, role, avatar version | `profiles` | the user; admins; staff only via RPC for their own cases | Supabase | until deletion (immediate erase once migration 600000 is applied; the profile row is kept anonymised) |
| Email, phone | `auth.users` | the user; admins via the panel | Supabase Auth, SMS provider (OTP) | same |
| Request contact (full name, address, phone, patient name, relation) | `request_contacts` | the beneficiary; the facility pharmacist; **not** the doctor (`doctor CANNOT read contact`) | Supabase | not defined (owner) |
| Medicine request, status, notes | `requests`, `request_events`, `request_notes` | the beneficiary (not notes); the assigned pharmacist and doctor; admins | Supabase | not defined |
| Prescription images | bucket `prescriptions` (private) | the beneficiary; the assigned pharmacist and doctor; admins (logged) | Supabase Storage | not defined |
| Donation + photos | `donations`, bucket `donation-photos` | the donor; the facility; admins. The public catalogue shows **no donor data** | Supabase | not defined |
| Licence number + documents | `professionals`, `facilities`, bucket `licenses` | the owner; admins (opening is logged) | Supabase | not defined |
| Push token | `device_tokens` | the owner | Supabase → Firebase (FCM) | until replaced (max 10 per user) |
| Notification text | `notifications` → `send-push` | the owner | Firebase / APNs. Requests and donations send a **title only** | not defined |
| Audit log | `audit_logs` | admins | Supabase | not defined |
| Feedback, reports, appeals | `feedback`, `reports`, `requests.appeal_reason` | the author; admins | Supabase | not defined |
| Device location | — | — | **nowhere** (used on the device only) | — |
| Map view | — | — | OpenStreetMap tile servers (IP address, tile area) | OSM policy |

**Sharing with third parties for advertising or marketing: none.** No ads, analytics or crash SDK.
**Medical data in push notifications:** none. Request and donation notifications send the title only (`supabase/functions/send-push/index.ts`).
**Prescriptions public?** No. The buckets are private; anonymous listing was denied on the production replica, and other-user access was denied in the test suites.

**Open items (owner/legal):** retention periods, and the scope of deletion (`03-Shared/REQUIRED-FROM-OWNER.md`).
