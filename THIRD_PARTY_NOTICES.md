# Third-party notices for the DramaMei local project

First-party DramaMei code covered by the owner-confirmed transfer and owned additions is proprietary under [LICENSE.md](LICENSE.md), copyright (c) 2026 Mahmoud Fouda. These notices preserve attribution and separate license terms for independent components. They do not transfer ownership of those components to DramaMei. See [separate-license audit](docs/rebranding/LICENSE-AUDIT.md).

- Laravel skeleton/framework: retain the complete [existing MIT notice](https://github.com/laravel/laravel/blob/12.x/LICENSE), including `Copyright (c) Taylor Otwell`.
- Bootstrap: retain [BOOTSTRAP-LICENSE.txt](https://github.com/twbs/bootstrap/blob/v5.3.8/LICENSE), its Bootstrap Authors copyright and distributed CSS/JavaScript headers.
- Bootstrap Icons/font: retain the complete [icons license](https://github.com/twbs/icons/blob/v1.13.1/LICENSE).
- Flutter/Dart/SDK packages and engine/icon-font components: preserved exact local license texts are in [FLUTTER-NOTICES.txt](docs/rebranding/licenses/FLUTTER-NOTICES.txt). The mobile Settings **Open-source licenses** page exposes Flutter's generated license registry; retain its built license assets.
- Composer production/development dependencies: preserved exact local notice texts are in [COMPOSER-NOTICES.txt](docs/rebranding/licenses/COMPOSER-NOTICES.txt). Keep vendor notices with any backend distribution.
- Legacy npm projects and native SDK obligations: see the scoped [third-party inventory](docs/rebranding/THIRD-PARTY-INVENTORY.md) and [locked declaration list](docs/rebranding/DEPENDENCY-LICENSES.csv). Metadata-only/unknown entries are not granted a license by this file.

The notice snapshots group identical texts by SHA-256 and list affected locked components. Each original copyright, license condition and disclaimer is retained inside its text. Do not replace them with a generic DramaMei copyright line. Historical source/docs and original asset files remain preserved. Release packaging must retain all applicable notices and satisfy any source/attribution/relinking obligations for the actual shipped libraries; this local notice preparation is not a publication approval.

Repository separation: historical inventory snapshots above describe the original combined repository. Only dependencies actually distributed in this project apply; the original project preserves all upstream notices. The Admin project retains the Laravel skeleton, Bootstrap and Icons notices in full. The Flutter project retains its generated LicensePage and Flutter notice snapshot. No third-party ownership or terms have changed.
