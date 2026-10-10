# Approved DramaMei artwork

Copyright (c) 2026 Mahmoud Fouda. All rights reserved.

The two owner-supplied PNG masters are preserved byte-for-byte in `source/`: the app icon and Arabic/English brand lockup. The approved mark is the cinematic M/play artwork in pink/purple. `production-assets.json` records SHA-256 and dimensions for mobile exports only. No redesign, cropping, recoloring or placeholder logo replacement is performed by separation.

`tools/branding/BrandAssetGenerator.cs` regenerates only this project's Flutter, Android and iOS PNG exports using contained resizing and platform safe padding. On Windows, from the repository root:

```powershell
Add-Type -Path tools/branding/BrandAssetGenerator.cs -ReferencedAssemblies System.Drawing,System.Web.Extensions
[BrandAssetGenerator]::Generate((Get-Location).Path)
```

The Admin project independently contains its own copied masters and web-only generator. No sibling project is required. iOS icons are opaque RGB; the manifest test verifies platform dimensions. Existing notice/asset ownership terms remain applicable.
