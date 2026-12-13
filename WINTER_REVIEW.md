# WINTER 26 review

## Source changes

Display version 2.3.0.26 WINTER, Android build 10. Existing readability/startup improvements are retained without changing content assets.

The mobile app uses one read-only configuration stream. Maintenance has a finite deadline, a lightweight foreground countdown and local release at expiry. The app-wide blocking layer retains the navigator beneath it. Remote hooks that had no usable consumer were removed. Version comparisons accept three/four numeric parts and WINTER labels.

Admin v2.0 replaces browser transactions with a callable server publication. The server reads the real role/config, validates changes, enforces fresh password auth, checks owner plus secret for blocking actions, rejects stale revisions and records an atomic audit entry. Direct client writes are denied by the matching rules. A one-minute scheduled task releases timed maintenance for older clients.

The panel has no demo, signup/password-reset/change UI or whole-snapshot rollback button. Active/staged blocking controls use red/yellow warnings. High-impact publication requires a note, review, PUBLISH and master key. Reopening remains available to approved admins without requiring the master key. Source contains no operational password/master key or service-account credential.

## Executed checks

- 28 Node state/policy/security tests passed. Includes owner/admin restrictions, master-key verification, password provider/session freshness, concurrency and maintenance time bounds.
- A mocked DOM interaction test passed for password login, no demo, warning state, mandatory master key, publication, reopening without key, role restriction and clearing sensitive inputs. This uses JSDOM, not a rendered browser or live Firebase.
- Standalone Dart release-version and countdown checks passed.
- Dart formatter parsed the edited source. JSON/XML/local imports/JS syntax and ZIP integrity were checked during packaging.
- All original bundled content asset hashes match the previous 2.2.0 source.

## Not verified here

Complete Flutter analysis, Flutter widget tests, Android compilation/installation, measured cold-start performance, live Firebase Auth/Functions/Scheduler/Secret Manager integration and Firestore-emulator execution remain unverified.

Earlier Flutter dependency setup was rejected by automatic approval review after a cloud-metadata connection attempt. Offline dependency resolution lacked cached packages. Native Chromium was unavailable and its download was blocked; no rendered visual-browser test is claimed. The DOM test is a narrower substitute.

The GitHub workflows and emulator contract are supplied for the next validation stage. Test in a separate Firebase project and on a signed Android build before permitting any production app-wide block. Check screen scaling/accessibility, Assamese labels, sleep/resume clocks, offline expiry, old-app version comparisons, owner account migration, direct-write denial and emergency reopening.

## Deployment and backup

Nothing was pushed to GitHub or deployed to Firebase. No billing plan, live user password, key or config was changed. Back up source through Git using the main repository's `operations` directory or the standalone admin package. Source backup does not back up Firestore data, secrets or signing keys.

Production identity remains com.azahar.islam114. Ops was a separate package. Original signing-key requirements and the outstanding content-permission gaps in CONTENT_SOURCES.md remain applicable.
