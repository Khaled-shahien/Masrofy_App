# Masrofy Privacy Policy

_Last updated: 25 December 2026_

Masrofy is a personal expense tracker that works entirely on your device.

## What we collect

**Nothing.** Masrofy has no account, no server and no analytics. We (the developer) never receive your transactions, budgets, wallet balances, notes, names or any other information.

## What stays on your device

- Your financial records are stored only on your phone, in an encrypted database: accounts and their balances, transactions (including refunds and split purchases), categories, budgets, bills and installments, savings goals, debts (including the names of people you enter), and settings. The encryption key is kept in your device's secure storage (Android Keystore / iOS Keychain).
- **Receipt photos** you attach are encrypted separately (AES-256-GCM) inside the app's private storage. Temporary copies made by the system photo picker are deleted as soon as the photo is saved.
- If you turn on **App lock**, your PIN is never stored. Only a salted, one-way hash is kept in secure storage. Biometric unlock is handled entirely by your device; Masrofy never sees your fingerprint or face data.
- A small **diagnostics log** of app errors is kept on the device. It contains only error types and technical stack traces, never amounts, notes, names or dates. It leaves your device only if you choose **Settings → Export diagnostics** and share the file yourself.

## Files you open

When you restore a backup or import a CSV bank statement, the file is read on your device only. Masrofy does not upload it anywhere, and the temporary copy the system file picker makes is deleted right after reading.

## Files you create

When you export a backup, an Excel file or a PDF report, the file is saved or shared wherever **you** choose (for example your Downloads folder or a cloud drive). You can protect a backup with a password: it is then encrypted (AES-256-GCM, key derived from your password with PBKDF2) and only that password can open it. Masrofy never stores the password, so a forgotten password cannot be recovered. **Backups saved without a password are not encrypted** and contain all your financial records (including names you enter in Debts), so store them somewhere safe and only share them with people you trust.

## Permissions

- **Biometrics** (Face ID / fingerprint) — only if you enable biometric unlock.
- **Camera and photos** — only when you attach a receipt photo to a transaction. The photo is resized, stored encrypted inside the app on your phone, and never uploaded. Receipt photos are **not included in backups**, so they do not move to a new phone with a backup file.
- **Notifications** — only if you turn on bill reminders, the daily reminder or budget alerts. The daily reminder is a fixed sentence without any of your data. Budget alerts say a budget is 80 % used or exceeded, never the amount. Reminders are scheduled on your device; they never include amounts, and the names of bills and money circles are hidden when app lock or "hide amounts" is on. Restarting the device re-arms them (Android "run at startup" permission).
- On Android, photos are taken and chosen through the system camera and photo picker, so Masrofy itself holds no camera or storage permission. On iOS, the system asks your permission the first time you take or choose a receipt photo.
- No location, contacts, microphone, internet or advertising permissions are requested, and there are no analytics, ads or crash-reporting services.

## Device backups

To protect your encrypted data, Masrofy turns off Android's automatic cloud backup of app data. To move to a new phone, export a Masrofy backup file and import it on the new device.

## Deleting your data

Use **Settings → Delete all local data**, or uninstall the app. Because nothing is stored anywhere else, this removes all your data permanently, including receipt photos (except backup files you exported yourself).

## Children

Masrofy isn't directed at children and doesn't knowingly collect any information from anyone.

## Changes

If this policy changes, the new version will be published at this address with a new date.

## Contact

Khaled Shaheen — via the project page: https://github.com/Khaled-shahien/masrofy_app
