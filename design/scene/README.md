# Painted scenes

The blossom shore behind Home (`FD #32` Q7, `ADR-043`, First Light FL-M1A). Zapisi and Ritam may use the same two pictures later through `ShorePainting`.

## Where the art comes from

- Painted on `2026-12-21` with OpenAI image generation in Codex. AI art, no photo, no third-party asset.
- Accepted by the Product Owner on `2026-12-22` ("Codex, day and night").
- The full-size paintings are not in git. Their checksums, so the right ones can be recognised:

| Painting | Pixels | SHA-256 |
|---|---|---|
| `Day.png` | 1254 x 1254 | `b93788398d5204232e69e56adb57e968582cccf4951a483e5edc16633b54dd5e` |
| `Night.png` | 1254 x 1254 | `29ff8e79c6e861562975c51bf50a75fd8a45b53c8e82105907f4925df84e00d2` |

## What ships

`ios/LittleRhythmApp/Resources/Assets.xcassets/Scene`. The paintings are HEIC at quality 0.9, sRGB, no transparency. The moon is a small PNG with a soft edge.

| Picture | Bytes | SHA-256 |
|---|---|---|
| `scene_shore_day.heic` | 666,722 | `b5ce25b2e652951dab638910356fa671ac3fd148be6d2851d3ad7d6569047869` |
| `scene_shore_night.heic` | 498,182 | `d22856f6ee2918c8dc3a4802d0ef0bd4209e02edfb4e0923473abcc5d19ffebc` |
| `scene_shore_moon.png` | 25,288 | `c4ab8da8a2da475861cb31f76770edde3824b301a931dc88fc1360a2666b4ccd` |

Together 1,190,192 bytes.

- **One edit:** the moon is cut out of the night painting and clean sky is painted over its place. `ShorePainting` hangs it lower than painted, in open sky, and Home leaves it out where words stand in its place. [`make_shore_art.swift`](make_shore_art.swift) writes all three files: `swift make_shore_art.swift <folder with the PNGs> <Scene folder> 0.9`.
- **Sharpness:** the paintings are 1254 px wide. The widest iPhone (440 pt at 3x) draws the day picture about 1340 to 1400 px wide, depending on how far down the hedgehog stands, so there it is enlarged by roughly 7 to 12 percent. A sharper version needs a larger painting.

## Limit

All scene art together stays under **2 MB** (2,000,000 bytes), apart from the 12 MB mascot limit. That is why it lives in `Scene` and never under `Mascot`. `SceneArtBudgetTests` in `LittleRhythmCore` checks it in `./scripts/check.sh` and in CI.
