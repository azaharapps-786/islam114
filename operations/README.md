# Islam114 Admin v2.0

Private dashboard and server-controlled publishing for Islam114 2.3.0.26 WINTER. This is source, not a new admin APK. The existing admin shortcut can open the hosted panel once deployed. Browsers can also install the dashboard to the home screen as a standalone web app.

## What changed

- Approved email/password sign-in with a tab-session login and a one-hour publish-session limit. No signup, forgot-password or change-password controls.
- Owner plus server-verified master key required to enable/extend maintenance, enable/change required-update controls, or pause a feature. A UI check alone is never trusted.
- Ordinary approved admins can publish banners/notices and reopen access. Project roles are provisioned outside this panel; nobody can grant themselves owner access here.
- Maintenance requires an estimated end within 24 hours. A red panel/yellow warning marks active or staged blocking controls. Publication requires a change note, review, PUBLISH confirmation and the master key when restricted.
- HH:MM:SS:milliseconds countdown, updated ten times a second while visible. This is an estimate based on the device clock, not millisecond-accurate service availability.
- WINTER 26 stops enforcing maintenance at the deadline even offline. A scheduled server transaction clears the flag for older builds, normally within the following minute plus network delay. Scheduler/network outages can delay older builds.
- Single authoritative config document, atomic history, revision/concurrent-edit checks, publish quotas, master-key attempt quotas and fresh password-session checks.
- Direct client writes to configuration, history, roles and rate-limit records are denied by the supplied rules. The trusted Admin SDK publishes only after validation.
- Demo mode, full-snapshot rollback buttons, Google-popup login, legacy public-passkey logic and unused remote controls are removed. The mobile app now has one config stream rather than unused announcement/push streams.
- No operational password or master key is embedded in source, Firestore public config or browser storage. Firebase Web configuration is public connection information, not administrative authority.

## Important deployment change

Hosting-only deployment is insufficient for v2.0. Publishing depends on `publishConfig` in `asia-south1`, the master-key secret and the supplied Firestore rules. The old v1.4 panel will lose direct publishing access after the new rules are deployed. Do not retain old public-write rules or add a direct-write fallback.

Cloud Functions deployment requires a Firebase Blaze billing project. Secret Manager, Functions, Firestore, Hosting and the one-minute Scheduler task can incur usage charges. No billing plan or live service was changed while preparing this kit. Review the Firebase console before deploying.

## Owner setup

1. Keep this directory outside any old deployment folder until testing is complete. Back up the live `app_config/current` document and existing rules through Firebase Console.
2. Enable **Email/Password** in Firebase Authentication → Sign-in method. Provision an administrator account yourself; do not add public signup.
3. Preserve the existing owner UID if you use the current account. `functions/tools/provision-password.mjs` can set a password for an existing Firebase UID without replacing its `admin_users` document. It requires an owner-controlled service-account JSON file **outside this repository**, an interactive terminal and explicit `GOOGLE_APPLICATION_CREDENTIALS`; it never probes a metadata endpoint. Use only on your own account, and revoke/delete that service-account key after provisioning. Do not paste credentials into chat or GitHub.
4. From this directory, install Node 22.22.2+ dependencies and run the checks.

```powershell
npm ci --ignore-scripts
npm ci --prefix functions --ignore-scripts
npm test
```

For the existing account, set the environment variable to the absolute private service-account file path outside your Git checkout, then run the provisioning tool. It prompts twice with hidden input. It does not assign a role.

```powershell
node functions/tools/provision-password.mjs HkUDeIjpiiUAsQhX98PsFqPDGdx1
```

If you instead provision a separate administrator account in Firebase Console, use its actual UID for `admin_users/{uid}`. Set `role` to `owner` for the master account, or `admin` for restricted staff. Owner role plus master key is required for blocking actions. Keep project-console IAM and service-account access limited too; project credentials can bypass application rules by design.

5. Sign in to the correct Firebase project.

```powershell
npx.cmd --yes firebase-tools login
```

6. Set a distinct random master key of 16–256 characters, preferably 32 or more. Store it in your password manager. Enter it only at the CLI prompt.

```powershell
npx.cmd --yes firebase-tools functions:secrets:set ISLAM114_MASTER_KEY --project islam114-7ba9c
```

7. Deploy the protected backend first. Do not change live control flags as a deployment test.

```powershell
npx.cmd --yes firebase-tools deploy --only functions:islam114-admin --project islam114-7ba9c
```

8. Deploy the rules that deny direct client publishing.

```powershell
npx.cmd --yes firebase-tools deploy --only firestore:rules --project islam114-7ba9c
```

9. Deploy the matching dashboard.

```powershell
npx.cmd --yes firebase-tools deploy --only hosting:admin --project islam114-7ba9c
```

10. Open https://islam114-admin-7ba9c.web.app/?v=20 and verify **Admin v2.0**. Start with a non-blocking banner change. In a test project/device, verify owner/admin separation, denied missing/wrong master keys, Qibla pause/reopen and a short maintenance expiry before enabling app-wide blocking in production.

An existing active legacy maintenance flag without an end time needs to be turned off or replaced with a timed owner-approved window. WINTER 26 deliberately ignores unbounded maintenance to protect offline access.

## Tests and GitHub

`npm test` runs 28 state/security/policy tests and a mocked DOM interaction check. DOM tests do not verify actual rendering or live Firebase access. `functions/shared/state.js` is a checked-in copy of browser validation; a test requires byte-for-byte equality.

The GitHub workflow also checks the current rules against a local Firestore emulator. It requires Java 21. It is included but was not executed in the preparation environment.

```powershell
npx.cmd --yes firebase-tools emulators:exec --config firebase.emulator.json --project demo-islam114 --only firestore "node test/rules-emulator.mjs"
```

Keep this whole directory in Git, including `admin`, `functions`, `firestore.rules`, both lockfiles and the workflow. You can keep it under the main app's `operations` directory or put the standalone administrator package into a separate private repository. Do not commit `node_modules`, `.env` files, service-account credentials, keys, passwords, signing material or local Firebase logs. Supplied ignore rules are a safeguard; review `git diff --cached` before each push.

No live deployment, password provisioning, secret creation, APK build or Firebase integration test was performed here. Read `DEPLOYMENT_CHECKLIST.md` before going live.

Official references: https://firebase.google.com/docs/auth/web/password-auth · https://firebase.google.com/docs/functions/callable · https://firebase.google.com/docs/functions/config-env · https://firebase.google.com/docs/functions/schedule-functions
