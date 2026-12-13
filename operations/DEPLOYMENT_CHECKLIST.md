# Deployment verification

- Confirm project `islam114-7ba9c`, site `islam114-admin-7ba9c`, region `asia-south1`, billing and budget alerts.
- Preserve the existing owner UID and approved role documents. Verify Email/Password sign-in works before switching panels.
- Keep the master key in Secret Manager. Never put it in a Firebase document, JS file, APK, GitHub secret output or repository.
- Run the GitHub workflow, including the emulator rule contract. The production rules replace application-wide write permissions; inventory any other apps sharing this Firestore database first.
- Deploy functions, then rules, then hosting. Old direct-write dashboards are incompatible with the new rules.
- A non-admin must not read audit history or publish. An admin must not pause any feature, enable maintenance or activate/change a required-update block even when a client claims master approval.
- The owner must be denied missing/incorrect keys. Repeated master attempts are limited to five per 15 minutes per UID. Publish attempts are limited to 30 per minute per UID. These quotas are server-side. Reopening does not consume master-key attempts.
- Expired password sessions must be denied. Role revocation must take effect on the next server transaction, including when a client keeps an old page open.
- Simultaneous drafts must not overwrite one another. A lost response requires reloading live settings/history before retrying; a timeout is not proof that no write happened.
- Check the new mobile release against the dashboard. Confirm one-minute maintenance automatically clears on the server, audit history records expiry once, and the new client releases its countdown at zero. Older apps may reopen later; offline devices cannot receive newly published controls.
- Verify maintenance preserves the mounted reader route and does not expose content or keyboard focus beneath the blocking screen. Check app pause/resume and text scaling.
- Display version is 2.3.0.26 WINTER; internal Android build is 10. A minimum higher than 2.3.0.26 can block this release. Old clients do not necessarily understand four-part versions or maintenance deadlines.
- In an emergency the project owner can restore `maintenance_mode: false` and `force_update: false` in Firebase Console. This bypass is deliberately outside the application panel and must be protected by project IAM.
- No deploy checklist can certify every phone, data-license permission or live cloud configuration. Complete a real signed-release test before public distribution.
