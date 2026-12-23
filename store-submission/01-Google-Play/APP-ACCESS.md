# Google Play — App access

Most of the app needs a login, so reviewers need test accounts.
**Status: NEEDS OWNER INPUT.** No reviewer accounts exist yet. I did not create accounts on production.

## Instructions to paste (fill in the bracketed parts)
```
The app requires sign-in. Use these test accounts (email + password):

1. Donor:        [email] / [password]
2. Beneficiary:  [email] / [password]   (phone already verified)
3. Pharmacist:   [email] / [password]   (attached to the test pharmacy "[name]")

Phone OTP login needs a real SMS; please use email login.
To see the full flow: as Donor, register a donation for the test pharmacy;
as Pharmacist, accept it; as Beneficiary, request the same medicine; as
Pharmacist, approve and reserve it; the Beneficiary's request shows a QR
receipt (Requests → the request).
```

## Before submitting (owner)
1. Create the 3 accounts on production. Use only test data, with an email address you control and a clearly fake name such as "Play Review Donor".
2. Make the pharmacist account a verified pharmacist of a **test facility** whose name clearly marks it as a test, so real beneficiaries are never sent there. Alternatively, hide the facility from the public list. ⚠ This is a data change on production, so it needs your approval.
3. The beneficiary account needs a verified phone. Either use a real SIM you own, or a Supabase Auth test phone number (Auth → Phone → Test OTP).
4. Keep the accounts active for as long as the app is listed.
