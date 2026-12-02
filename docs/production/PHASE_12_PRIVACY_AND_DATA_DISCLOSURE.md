# Phase 12 — Privacy & Data Disclosure

The policy text is in `docs/PRIVACY_POLICY.md`. In this mission it was corrected to match the code:
- the complete list of stored data, including debts with people's names, bills and receipts;
- the iOS camera/photo permission prompt;
- deletion of temporary picker copies;
- the app name spelled one way throughout.

It still needs to be **hosted at a public URL**. That is an owner action.

## Google Play — Data safety answers
| Question | Answer |
|---|---|
| Does the app collect or share any required user data types? | **No.** Nothing is transmitted off the device. All processing is local, and Play's definition of "collect" is transmission off the device. |
| Is data encrypted in transit? | Not applicable (no transmission) |
| Can users request deletion? | Yes: Settings → Delete all local data, or uninstall |
| Note | Backups and exports leave the device only when the user saves or shares a file. This is a user-initiated transfer to a destination the user chooses. |

## Google Play — Financial features declaration
Select that the app does **not** offer:
- personal loans, payments or transfers, banking, credit, crypto, insurance, or trading;
- investment or financial advice.

If the form requires a category, choose the closest option for **personal budgeting / expense tracking** ("Other" with the description "Personal expense and budget tracking; manual entry; no money movement"). Do not tick wallet or payment features: the app does not move money.

## Apple — App Privacy
**Data Not Collected** for every category. No tracking.

## Retention
Data stays until the user deletes it or uninstalls the app. No developer-side retention exists.

## Information the owner must supply (not invented here)
- Developer or company name as it should appear in the stores and in the policy.
- A support email address (the Play Console requires a developer email; Apple requires a support URL).
- The public URL where the privacy policy will be hosted.
- The final app name (the rename is deferred; see `app-rename-deferred` in project memory).
