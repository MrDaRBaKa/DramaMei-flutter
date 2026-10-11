# Task rewards presentation

Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

The Laravel rewards endpoint supplies task titles, reward amount, eligibility, claimed state, kind, threshold, progress and recurrence. The API rewards screen describes daily check-in, email verification and published-drama favorites in Arabic/English. Daily check-in resets at the platform's calendar midnight. Other tasks remain one-time.

Claiming calls the existing authenticated endpoint and then refreshes the session/wallet from the server. The UI cannot manufacture Coins or entitlements. A cached deleted task shows an unavailable message and refreshes the list; it never credits locally. Server-reported progress is displayed for favorites tasks. Successful credit shows a verified acknowledgement; Claimed disables the button.

LOCAL_DEMO remains independent. AdMob and payment activation gates are unchanged. The new widget tests use explicit fixture transports to check presentation, balance refresh and deleted-task handling; Laravel tests separately verify database transactions, concurrency and authorization.

Verification commands: `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, and Android debug builds with `APP_ENV=local_api`/`APP_ENV=local_demo`. The API emulator origin remains `http://10.0.2.2:8001`; production requires HTTPS. Optional real HTTP tests require the ignored local fictional credentials and an explicit `RUN_LOCAL_HTTP_TEST` flag.

Verified 11 October 2026 with the existing Flutter 3.47.6 lockfile: dependency enforcement passed without version changes, analysis reported no issues, and 196 tests passed. One opt-in live HTTP test was skipped; its ignored fictional fixture is absent, so it is not reported as passed. Both LOCAL_API and LOCAL_DEMO Android debug builds passed. The API APK was installed without clearing app data and its activity started on Pixel_8. No production services were deployed or enabled.
