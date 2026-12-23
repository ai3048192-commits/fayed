# App Store Connect — App Review Information

| Field | Value | Status |
|---|---|---|
| Sign-in required | Yes | READY |
| Demo account user name / password | Same 3 test accounts as Google Play (`../01-Google-Play/APP-ACCESS.md`). Apple has one user/password field: put the **Beneficiary** account there and the other two in the notes | NEEDS OWNER INPUT |
| Contact first/last name, phone, email | — | NEEDS OWNER INPUT |
| Attachment | optional | — |

## Notes for the reviewer (paste; fill in the brackets)
```
Life for Others connects people who have unused, sealed medicine with
people who need it, through pharmacies and charities that our team has
approved after checking their licences. The app does not sell or deliver
medicine and does not give medical advice: medicine is dispensed only by a
licensed pharmacist at an approved facility, against a one-time QR receipt.

Test accounts (email login):
- Beneficiary: [email] / [password] (phone already verified)
- Donor:       [email] / [password]
- Pharmacist:  [email] / [password] (test pharmacy "[name]")

Flow: Donor → Donate → choose the test pharmacy. Pharmacist → accept.
Beneficiary → I need medicine → request it. Pharmacist → approve and reserve.
Beneficiary → Requests → the request shows the QR receipt.

Account deletion: Account → Delete account.  [confirm the path once the deletion feature ships]
Camera: medicine/prescription photos and QR scanning. Location: used only
on the device to sort nearby facilities; never sent.
The service is operated by [legal entity name], [country].
```

## Export compliance (encryption)
The app uses only standard encryption provided by the OS and HTTPS (TLS) to talk to Supabase and Firebase. Prescription files are hashed with SHA-256 (the `crypto` package) to detect duplicates; hashing is not encryption. **Proposed answer:** "uses only exempt encryption". You can add `ITSAppUsesNonExemptEncryption = NO` to `Info.plist` so the question is not asked for every build. ⚠ This is a legal declaration, so the owner confirms it. I did not add it.
