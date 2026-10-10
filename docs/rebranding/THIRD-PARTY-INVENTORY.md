> **Final branding update (10 October 2026):** approved raster originals are now supplied and integrated; personal owner credits are removed from product UI. Earlier missing-art/placeholder/screenshot descriptions below are historical. Current results and remaining macOS work are in [final branding report](../final-branding/REPORT.md).

# Third-party source and asset inventory

> **Current cleanup update:** the owner-approved legacy source retirement and dependency pruning are recorded in [cleanup verification](../cleanup/VERIFICATION.md). The current declaration inventory has 268 components (158 Flutter, 110 Composer). The old 840-row declaration inventory and earlier Flutter notice text are preserved in docs/history. The table/counts below describe the earlier pre-cleanup audit, not packages still shipping. Retired npm metadata is historical; required RevenueCat native serializers and the unresolved iOS lock are recorded separately.

Audit date: 10 October 2026. See [publication blockers](LICENSE-AUDIT.md). Metadata and installed notice texts are distinguished below; no missing license is inferred to be permissive.

## Application and asset groups

| Component/location | Provenance / license evidence | Action |
| --- | --- | --- |
| Inherited Flutter `lib/`, native scaffolding, original tests/tools | Historical source plus accepted owner-confirmed code transfer | First-party scope is proprietary under root LICENSE.md; preserve history and separate third-party portions |
| Legacy `admin/`, `cloud_functions/`, `workers/`, `hosting/` | Transferred first-party source, separate dependency terms | Preserve; inactive in LOCAL_DEMO/LOCAL_API; do not run/deploy original services |
| Independent `backend/` | Laravel MIT skeleton notice, proprietary application metadata and owned custom implementation | Retain Taylor Otwell and dependency notices; first-party additions covered by root LICENSE.md |
| Retired upstream launcher artwork and `splash_hero.png` (preserved in the original archive) | Supplied upstream screenshot/artwork; artist/license unknown | Preserve bytes; not approved DramaMei assets; replacement/rights clearance required |
| Android mipmaps/adaptive foreground/launch logo and iOS AppIcon PNGs | Derived from the same inherited artwork | Legacy local placeholders only; final icon integration pending |
| `tools/splash-infinite-stream/assets/` | Copies/derivatives of inherited artwork | Unknown artwork rights; composition is not part of current mobile runtime |
| `assets/demo/{lantern,clock,letters}.png`, `demo_test.mp4` | Phase 1 local generator; gradients/synthetic FFmpeg test source; no downloaded footage | Fictional demo evidence; generator retained; no real streaming-content rights implied |
| `lib/shared/widgets/demo_poster_art.dart` | Phase 2D original local vector illustration source | Preserve; not copied movie posters or final brand logo |
| Existing Flutter vortex/play animation and generic `BrandMark` | Source-drawn existing UI components | Local preview only; not described as an approved stylized-M production logo |
| Phase 2D/current screenshots | Actual fictional local app/admin evidence | Historical screenshots retain old brand; new captures show rebranding; not production store screenshots |
| `backend/public/admin-assets/vendor/` | Bootstrap 5.3.8 and Bootstrap Icons 1.11.3; included MIT files/headers/font resources | Retain full notices and headers |
| `backend/resources/views/welcome.blade.php` | Laravel scaffold; Tailwind MIT banner and Instrument Sans remote-font reference | Not the admin entry point; not fetched in local verification; retain banner; clear exact font/version before any future use |
| Flutter Material icon font / Cupertino icon font / SDK fonts | SDK/package notice texts and Flutter engine aggregate notices | Retain bundled registry; use actual shipped notices for release |
| Google/Firebase/AdMob/RevenueCat native SDKs, BetterPlayer native dependencies | Plugin licenses plus separate native SDK/library/service terms | Existing adapters retained, independent modes do not activate production services; final release binary/native SBOM still needed |

No custom `.ttf`/`.otf` font family is declared in the mobile pubspec. Platform system text rendering is distinct from icon fonts bundled by Flutter and plugins. No new font or copyrighted artwork was downloaded for this rebranding.

## Locked dependency evidence

[DEPENDENCY-LICENSES.csv](DEPENDENCY-LICENSES.csv) contains **840 resolved entries**: **194 Flutter/Dart/SDK components**, **110 Composer dependencies**, and **536 legacy npm lock entries** (including platform-specific/dev entries). These counts are inventory entries, not a claim that all ship in a mobile binary. Flutter roles include test/build tooling; Composer production/dev roles are marked. Legacy npm rows come from the three tracked lockfiles; duplicate/platform entries remain explicit.

Flutter and Composer notice texts were read from the installed locked packages, not guessed from package names. Each notice has a SHA-256 and exact text snapshot in [FLUTTER-NOTICES.txt](licenses/FLUTTER-NOTICES.txt) or [COMPOSER-NOTICES.txt](licenses/COMPOSER-NOTICES.txt). SDK packages without their own file inherit the Flutter repository LICENSE. `sky_engine` is explicitly marked as aggregated multi-component notices; do not interpret it as a single license.

The CSV's Flutter license labels are text classification aids, not definitive SPDX/legal conclusions; the exact text controls. Composer declarations are preserved with alternative licenses distinguished, and Nette's actual installed notice confirms alternatives. Legacy npm declarations are metadata only: their complete tarball licenses/notices were not downloaded or certified. `limiter@1.1.5` has an UNKNOWN lock entry and remains unresolved. LGPL worker tooling and CC-BY build data require scope-specific review before distributing those legacy projects.

The HyperFrames composition invokes version 0.6.70 through npx and loads GSAP 3.14.2 by CDN. Neither is a current Flutter/Laravel runtime dependency; no lock or complete installed notice is present for this tool chain. Licensing it, rendering new compositions or publishing it is outside this task.

## Reproduce the inventory

After installing only the existing locked dependencies, run:

```powershell
python tools/rebranding/license_inventory.py
```

The tool reads local package configuration, Composer lock/vendor notices and tracked npm locks, writes only this audit's CSV/notice snapshots, and performs no installation or service access. It records normalized package evidence rather than personal cache paths. A final shipping inventory must additionally inspect APK/AAB/iOS frameworks, native transitive notices and chosen platforms; local package evidence alone is not final release clearance.
