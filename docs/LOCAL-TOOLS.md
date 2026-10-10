# Local mobile and cross-system tests

Windows launchers resolve this Flutter project root, use the SDK from PATH or FLUTTER_EXECUTABLE, and accept a configurable service URL. They do not start/read a Laravel source project. The API default in the launcher is `http://10.0.2.2:8001`; the preserved direct Dart default is port 8000, so pass API_BASE_URL explicitly if the service runs on 8001.

Browser/ADB refresh verification in `tools/local_api/verify_admin_refresh.cjs` and `tools/phase2d/verify_admin_refresh.cjs` is optional cross-system tooling. Supply ADMIN_TEST_URL, ADMIN_CREDENTIALS_FILE, LOCAL_FIXTURE_FILE and an explicitly installed ADMIN_PLAYWRIGHT_MODULE; all are local/private inputs. No sibling source directory is required. Playwright 1.58.2 and Chromium can be installed in ignored build/phase2b-browser exactly as documented by DramaMei-Admin. Set ADB_EXECUTABLE/ANDROID_DEVICE for a nonstandard emulator configuration.

Screenshots from these checks are build outputs rather than checked-in user/credential records. The Python capture tools depend on a booted emulator and local API fixture when --api is selected; they are development tools only. Do not publish raw logs from native Flutter tests: command lines may contain fixture dart defines. Normal debug/release APKs are built without fixture defines.

For a fixture supplied by the local backend, copy only its fictional values to ignored build/phase2c-local-fixture*.json, set APP_ENV=local_api and API_BASE_URL=http://10.0.2.2:8001. No production password/token belongs in that file or in a normal app build. See VERIFICATION.md for the optional host HTTP test and native session/player checks. Capture tools and tests preserve current identifiers and secure channels; previous private app sandboxes are not silently imported after an application ID change.

Native process-restart verification must pass `--no-uninstall` to both integration-test invocations. Flutter integration tests otherwise uninstall the app after each run by default, intentionally deleting its private encrypted session. The existing restore test is run immediately after the fresh API workflow with the same fictional fixture.
