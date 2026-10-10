# Final brand cleanup

Work is on `feature/brand-name-cleanup` in this independent Flutter repository. The retired monorepo, streaming project, original notices and dependency versions remain unchanged. No automatic push or deployment is part of this cleanup.

Appearance and fictional demo migration recognizes the versioned schema suffix in the current app's private directory. A unique previous regular file can be copied to the DramaMei filename; previous bytes remain intact. Current DramaMei state always wins, corrupt current state never restores an older wallet, ambiguous files fail and symlinks are not followed. API sessions/wallets never use demo migration.

Laravel runs separately on local port 8001. Pixel_8 LOCAL_API uses `http://10.0.2.2:8001`; LOCAL_DEMO remains independent. Application ID remains `com.dramamei.app`. Reinstall with `adb install -r` preserves private data.

Known limits remain: intentional `503 MEDIA_NOT_CONFIGURED` until secure media delivery, unfinished commercial payments/AdMob, and macOS CocoaPods/Xcode verification. No production endpoint is used for this verification.

## Verification: 10 October 2026

Locked dependency install passed without version changes. Flutter analysis: zero issues. Full unit/widget suite: 189 passed, one default opt-in HTTP skip; that actual local Laravel HTTP test passed separately. Native Pixel_8: offline demo workflow passed; encrypted session restoration, persisted entitlement/wallet/history and protected media denial passed. Both debug environments built successfully. The final installed APK is normal LOCAL_API on emulator port 8001, built with JDK 17 copied to the new ignored tooling directory. Native test credential defines are not in the final APK. Existing API state is retained using install -r, and local demo state remains separate.
