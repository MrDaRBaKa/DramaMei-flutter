# Guest access, account security and the economy

Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md. Third-party notices remain unchanged.

This repository remains independent of the Laravel source tree and hosting provider. Start the documented local backend separately, then use `RUN_LOCAL_API.bat` (or `flutter run --dart-define=APP_ENV=local_api --dart-define=API_BASE_URL=http://10.0.2.2:8001`). The emulator reaches the host through `10.0.2.2`; the host HTTP test uses `127.0.0.1`. Production configuration still requires HTTPS at the configured `https://api.dramamei.online` origin. Nothing is deployed or routed to production by this feature.

## User experience

Login offers **Continue as guest** and a secure forgotten-password email request. Guests browse published series/reels and explicitly FREE episodes without a fake account, wallet, entitlement or token. Paid episodes show a sign-in prompt; rewards/subscriptions show an informational page and a sign-in prompt. Wallet, favorites/history and private profile routes remain authenticated. Server authorization still decides access. FREE and entitled API playback returns `503 MEDIA_NOT_CONFIGURED` until protected streaming exists, with no media URL fallback.

The additive `/me` fields `is_vip`, `vip_expires_at`, `email_verified` and `must_change_password` are optional for older responses. A mandatory password change redirects to account security before wallet/history requests. Password change supplies the current password and confirmation, then clears the encrypted native token after the server revokes sessions. Reset and verification links use the backend's secure email/browser workflow. No password, server key or reset token is bundled in the application.

The API reward page loads actual server settings/tasks and displays the backend wallet. Owner-approved defaults are **disabled, zero Coins per advertisement and zero daily limit**; no tasks are enabled. Configured future ads use an authenticated server intent with a nonce/user/unit and SDK server-side verification options. Consent is checked before loading. Dismissal/completion never grants Coins; the client polls the server's verification result and refreshes its wallet only after verification. Pending completion remains pending. Failed/unavailable ads display a message and do not mutate balances. Legacy generic client-callback and local reward mutation interfaces remain blocked in API composition; `ApiBusiness` uses the verified flow explicitly.

Limited tasks display server-authored Arabic/English names and server eligibility/claim flags. Claims send only the task identity; no amount or invented completion proof. The backend verifies email or published favorites and limits each task to one claim. New reward ledger types display as rewards, retaining exact server deltas. No direct Coin purchase packages were added.

Subscriptions load public server plans: the initial monthly plan is **50 EGP** and opens all paid episodes **only while a verified VIP is valid**. VIP can skip paid prerequisites for playback; it cannot manufacture permanent ownership or a wallet debit. Previous permanent unlocks remain after VIP expires. UI expiry uses UTC timestamps, while the backend independently checks the purchase/user/validity. Billing is explicitly unavailable: no button charges money or accepts a client purchase as entitlement.

LOCAL_DEMO retains its independent fictional, offline catalog/wallet/reward/player behavior. It does not call the API, AdMob or Firebase. Arabic/English, RTL, Light/Dark/System, immersive player restoration, promotional Reels and Continue Watching remain in place.

## Compatible API additions

The original 21 operations remain; the Laravel OpenAPI now lists 34, including forgotten password, account password/verification/session metadata, reward settings/intents/SSV/task claims and subscription plans/history/purchase-unavailable. `/me` gains the four optional security/VIP fields; wallet transactions gain bonus-only `ad_reward` and `task_reward` types. FREE playback permits absent Bearer tokens; invalid supplied credentials do not confer access. Authenticated errors use the existing typed failure layer and translated messages.

Backend business rules, schema, AdMob crypto, RBAC and pending live store verification are documented in the independent Admin repository's `docs/business/`. No direct database connection, provider secret or dependency on sibling source paths was introduced.

## Verification and private fixtures

Run `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, then debug APK builds for `APP_ENV=local_api` and `APP_ENV=local_demo`. Do not update dependencies as part of this feature.

The normal test suite intentionally skips one local HTTP test because it needs an explicitly running Laravel/MariaDB service and an ignored fictional fixture. Run it separately with:

```powershell
flutter test test/unit/data/local_api_live_test.dart --dart-define=RUN_LOCAL_HTTP_TEST=true --dart-define=LOCAL_FIXTURE_FILE=build/phase2c-local-fixture-7.json --dart-define=LOCAL_TEST_API_URL=http://127.0.0.1:8001
```

The fixture suffix is an example; create a new guarded local fixture when needed. Never put passwords/tokens in normal APK defines or tracked files. Native guest and restart checks use `integration_test/business_guest_test.dart` and `integration_test/local_api_restore_test.dart`, a booted emulator, the fixture defines file and `--no-uninstall` to preserve the encrypted session across app processes. Guest tests preserve the existing appearance settings and restore only their explicitly provided fictional account.

Native test APKs can contain fictional fixture defines and remain private build artifacts. Rebuild/install a normal LOCAL_API APK without fixture defines after verification. Screenshots, test logs, local tooling and credentials stay under ignored build/tooling directories. The runtime session stays in the app's encrypted native storage.

Production ads, SMTP, Play/App Store receipt verification, billing/renewal/refund flows and private media remain pending approved integration and staging verification. Local signed test callbacks establish the code's verification/atomicity behavior, not live Google ad delivery. iOS compilation/runtime verification requires a macOS/Xcode environment; Android is verified on this Windows/Pixel 8 environment.
