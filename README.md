# DramaMei-flutter

Independent Flutter mobile application for Android and iOS, with the cinematic DramaMei interface, Arabic/English localization, RTL support, persistent Light/Dark/System themes, full-screen episode player, offline demo and server-authoritative Laravel API repositories.

Application identifiers remain `com.dramamei.app` on Android/iOS, as approved for the unpublished application. This separation does not change the current identifiers, native secure-storage channels or signing references. Laravel and the streaming server are separate projects; no backend source is required to build this application.

## Toolchain and dependencies

Verified SDK: Flutter 3.47.6 / Dart 3.13.5. Install a compatible Android SDK and JDK 17; iOS requires macOS, Xcode and CocoaPods. Retain `pubspec.lock`; no dependency versions were upgraded during separation.

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

`analysis_options.yaml` is included in this new complete project, including the existing generated build/native directory exclusions. The original project's protected analyzer modification was not edited or staged.

## Local development

Start Pixel_8 through Android Studio, then run `RUN_LOCAL_DEMO.bat`, or:

```powershell
flutter run -d emulator-5554 --dart-define=APP_ENV=local_demo
```

LOCAL_DEMO uses fictional bundled images/video and local demo Coins; its composition blocks Dart HTTP and constructs no live backend, Firebase, advertising or purchases. Demo Coins have no commercial value.

Start the separately cloned Laravel application using its own README. For its default new-project port 8001:

```powershell
powershell -ExecutionPolicy Bypass -File tools/local_api/run_local_api.ps1 -ApiBaseUrl http://10.0.2.2:8001
```

`10.0.2.2` reaches Windows loopback from the Android emulator. `API_BASE_URL` is centralized in `ApiConfig`. LOCAL_API permits debug loopback/emulator HTTP only; release builds reject it. API mode uses encrypted native token storage, server wallet/entitlements, persistent API favorites/progress and idempotent sequential unlocks. It never grants simulated API rewards. No original Firebase services are contacted.

## Android builds

```powershell
flutter build apk --debug --dart-define=APP_ENV=local_demo
flutter build apk --debug --dart-define=APP_ENV=local_api --dart-define=API_BASE_URL=http://10.0.2.2:8001
```

Set local `JAVA_HOME` and Android SDK configuration outside Git. `android/local.properties`, keystores and `android/key.properties` are ignored. Set all release signing entries in private `android/key.properties` and confirm the Gradle signing report uses the intended upload key before any release. The inherited debug-signing fallback is retained; a successful unsigned/debug-signed build is not store readiness.

## Production API and iOS preparation

```powershell
flutter build appbundle --release --dart-define-from-file=dart_defines.production.example.json
```

The safe example selects production HTTPS DNS at `https://api.dramamei.online`; no server secret belongs in defines. Production API startup reuses existing API repositories and encrypted sessions. Advertising/purchases remain disabled, playback remains unavailable until the real signed-media integration is accepted. This command is a documented future release step, not an executed release/store deployment.

On macOS, install the locked Flutter dependencies, run CocoaPods in `ios/`, open `ios/Runner.xcworkspace`, configure the Apple team/provisioning privately, and run `flutter build ios --release --dart-define-from-file=dart_defines.production.example.json`. iOS/macOS signing/builds have not been tested on this Windows workstation. Existing Podfile/lockfile and native identity are preserved. The inherited Podfile.lock is stale: it still records removed Firebase pods, an older purchases_flutter native pod and lacks share_plus. On macOS use `pod install` (not blanket `pod update`), inspect reconciliation/version changes, then compile/test before treating iOS as reproducible or release-ready. No native lockfile was invented or upgraded on Windows.

See [guest access, verified rewards and VIP account security](docs/BUSINESS-INTEGRATION.md), [verification and optional live test](docs/VERIFICATION.md), [local integration tools](docs/LOCAL-TOOLS.md), [independent API/media integration](docs/INTEGRATION.md) and [separation audit](docs/separation/AUDIT.md). Approved original logos and platform asset hashes are described in [branding](assets/branding/dramamei/README.md). [LICENSE.md](LICENSE.md) and [third-party notices](THIRD_PARTY_NOTICES.md) preserve ownership and upstream terms.

Native process-restart verification must pass `--no-uninstall` to both integration-test invocations. Flutter integration tests otherwise uninstall the app after each run by default, intentionally deleting its private encrypted session. The existing restore test is run immediately after the fresh API workflow with the same fictional fixture.
