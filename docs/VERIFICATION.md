# Separation verification ? 10 October 2026

Executed from the independent DramaMei-flutter root on Flutter3.47.6/Dart3.13.5, JDK17 and the actual Android Pixel_8 emulator. No Laravel source is present or needed for mobile builds. Pubspec/lock selections are unchanged from the approved source snapshot.

| Check | Observed result |
| --- | --- |
| Offline pub get --enforce-lockfile | Passed, no lockfile change |
| Flutter analysis after final configuration changes | Zero issues |
| Full Flutter unit/widget suite | 188 passed, one explicitly skipped default optional HTTP test |
| Opt-in live HTTP security test | One passed separately against real Laravel/MariaDB on loopback8001 |
| Pixel_8 native encrypted-store + player channels | One passed |
| Pixel_8 real bundled BetterPlayer play/pause/seek/disposal | One passed |
| Pixel_8 actual API catalog/login/favorites/wallet/unlock/progress/playback workflow | One passed using fresh admin/API-created fictional data |
| Pixel_8 separate-process encrypted-session restore/logout/relogin | One passed with --no-uninstall |
| Android LOCAL_DEMO / LOCAL_API normal debug builds | Passed from this independent root without fixture credentials |
| Approved mobile artwork manifest hashes/dimensions | Passed; web exports removed from the mobile-only manifest |
| Node/Python helper syntax | Passed |

API tests call the actual independently running Laravel service at http://127.0.0.1:8001 (emulator10.0.2.2:8001). The server remains authoritative: native checks preserve bonus-first single deduction, duplicate-key replay, sequential rejection, scoped favorites/progress and 401/403/404/503 playback responses. Readback on the real database confirms paid120/bonus30, one purchased entitlement, one unlock ledger entry and seven seconds progress. LOCAL_DEMO remains independent and its tests block network access. Tests preserve UI localization/RTL/theme/system-bar restoration and prevent simulated API credits.

The default skip is `opt-in real Laravel HTTP rejects forged client balances and entitlements` in test/unit/data/local_api_live_test.dart. Its RUN_LOCAL_HTTP_TEST define is false by default because ordinary unit tests must not require a database/server or private credential fixture. It is not counted as passed in the 188 result. Separate execution:

```powershell
flutter test test/unit/data/local_api_live_test.dart --dart-define=RUN_LOCAL_HTTP_TEST=true --dart-define=LOCAL_TEST_API_URL=http://127.0.0.1:8001 --dart-define=LOCAL_FIXTURE_FILE=build/phase2c-local-fixture-5.json
```

This particular adversarial test expects an existing review fixture with paid120 and an unowned paid episode. Create appropriate fictional fixtures through the documented backend tools, never real credentials. Native purchase workflow tests require a fresh credited/unlocked fixture; preserve it and use a different fixture for another full purchase run rather than resetting existing data.

```powershell
flutter test integration_test/local_api_test.dart -d emulator-5554 --no-uninstall --dart-define-from-file=build/phase2c-local-fixture-7.json
flutter test integration_test/local_api_restore_test.dart -d emulator-5554 --no-uninstall --dart-define-from-file=build/phase2c-local-fixture-7.json
```

The first restart attempt used Flutter's default uninstall-on-completion behavior, which deleted the encrypted session and caused the restore test to time out. Repeating the sequence with --no-uninstall passed; this was test orchestration, not a bypass of server/native security. Initial trailing-comma analyzer findings were corrected; final analysis is zero issues. Raw logs and credential-bearing integration APKs remain ignored; normal APKs are built separately without test defines.

Production config tests accept configurable HTTPS DNS origins and reject HTTP, literal IPs, credentials/query/fragments and release local HTTP. Explicit production composition uses API repositories and disables simulated rewards/ads/purchases. No production service was contacted to exercise that config. Intentional 503 playback is preserved on both client/server; no public-media fallback was added.

Known platform limitation: this Windows run does not certify iOS. The preserved Podfile.lock still has retired Firebase/native pins and pre-existing purchases_flutter/share_plus inconsistencies. Use pod install on macOS, review all native resolution changes without blanket pod update, then run Xcode/native tests before iOS release. Dart/Android have no Firebase runtime dependencies, initializer or developer project connection. Production signing, AdMob verification, real purchases and expiring media URL parsing/refresh remain release prerequisites. No Hostinger/Oracle deploy or changes to the streaming server occurred.

Original source and all uncommitted work remain preserved. New source Git history starts from reviewed snapshots; original full history stays local. Original analyzer modification/root zero-byte flutter file are untouched and unstaged; the new complete Flutter project's copied analysis config is intentionally included. See separation/AUDIT.md and INTEGRATION.md.
