> **Also in this folder (FD #28 motion drop, branch `art/build1-raw`):** `N1.png`, `N2.png`, `N3.png`, `K2_wake_stretch_take1.mp4` / `_take2.mp4`, `K3_cuddle_take1.mp4` / `_take2.mp4`, and `N1_frame_16x9.jpg`. Provenance, QC notes, and intake instructions: [`MOTION_RAW.md`](MOTION_RAW.md). The JPEG inventory below is the older Session 11 source drop and is unchanged.

# Mascot Incoming Deliveries — Gouache Hedgehog 02

Staging folder for founder-curated mascot source art. **These files are not shipped in the app bundle.** Session 11 (`PREMIUM-UI-011`, Account A) converts them into `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/*.imageset` per [`../README.md`](../README.md).

## Provenance

Original artwork owned by **Luka Kljajic**, character **Gouache Hedgehog 02** (warm storybook gouache: cream face, sage/slate spines, terracotta belly). Curated outside the repo (Raroque method: many prompts, style mix, then keep). Source working files lived at `/workspace/mascot-candidates/hedgehog02-states/` and were copied into this folder **byte-for-byte** (no recompress, no resize, no background removal, no color-temperature pass).

Luka also provided the labeled 11-state contact sheet (pixels identical to the candidates `contact.png`; the smaller of the two identical encodings is stored here).

## Naming

Canonical names follow the mascot spec and what `EmptyStateView` already looks up:

```text
mascot_<state>_<day|night>.jpeg
```

The parent brief example `hedgehog_<state>_<day|night>.png` was **not** used. Session 11 and `design/mascot/README.md` both require `mascot_<state>_<day|night>`.

## What this drop is — and is not

The export spec asks for **transparent sRGB PNG (or PDF), 1024 × 1024**, with backgrounds cut out or matched to Day `#F7F4EF` / Night v3 `#101413`. This drop is still the **raw founder source**:

| Spec target | This drop |
|---|---|
| Transparent PNG / PDF | Opaque **JPEG** (plus one reference PNG contact sheet) |
| 1024 × 1024 | **2048 × 2048** masters (keep; Session 11 should downscale after cutout) |
| Background `#F7F4EF` / `#101413` or alpha | Solid painted backgrounds close to, but not equal to, those tokens (see table) |
| `<= 150 KB` per imageset, `<= 2 MB` total in the catalog | Not applied yet — do not bundle these JPEGs |

Session 11 **must** still: remove or match backgrounds (preferred: clean alpha, no fringe on `#F7F4EF` or `#101413`), convert to sRGB PNG, size to the 1024 master, slice `@2x`/`@3x` (or PDF), and meet the catalog budget. Do not copy these JPEGs straight into `Assets.xcassets`.

## Inventory (11 individual states + contact sheet)

Measured on the files as committed. Background hex is the **median** of an 60 px border, not a single corner pixel.

| File | State | Variant | Format | Dimensions | Bytes | Median background | sha256 (first 12) | Role |
|---|---|---|---|---|---:|---|---|---|
| `mascot_idle_day.jpeg` | `idle` | day | JPEG RGB | 2048 × 2048 | 1,253,492 | `#F6EFE7` | `a6e1ffe1514a` | Required |
| `mascot_idle_night.jpeg` | `idle` | night | JPEG RGB | 2048 × 2048 | 1,215,108 | `#171915` | `0d891c4f29a3` | Required |
| `mascot_blink_day.jpeg` | `blink` | day | JPEG RGB | 2048 × 2048 | 1,255,798 | `#F7EFE5` | `bb79a9b3e250` | Required |
| `mascot_wave_day.jpeg` | `wave` | day | JPEG RGB | 2048 × 2048 | 1,085,146 | `#F7EEE5` | `9ad5699cbe17` | Required |
| `mascot_privacy_day.jpeg` | `privacy` | day | JPEG RGB | 2048 × 2048 | 1,168,176 | `#F7EFE7` | `e9a2440c25c7` | Required (acorn) |
| `mascot_sleeping_day.jpeg` | `sleeping` | day | JPEG RGB | 2048 × 2048 | 1,127,465 | `#F6EFE7` | `6b27e0f1edd7` | Required (signature pose) |
| `mascot_sleeping_night.jpeg` | `sleeping` | night | JPEG RGB | 2048 × 2048 | 999,203 | `#141913` | `bd2fd6a0e928` | Required (signature pose) |
| `mascot_searching_day.jpeg` | `searching` | day | JPEG RGB | 2048 × 2048 | 1,260,065 | `#F7EEE7` | `f16c59665c1f` | Required |
| `mascot_reading_day.jpeg` | `reading` | day | JPEG RGB | 2048 × 2048 | 1,227,557 | `#F6EEE5` | `45e5184bc8dd` | Required |
| `mascot_resting_day.jpeg` | `resting` | day | JPEG RGB | 2048 × 2048 | 1,689,474 | `#F7EFE7` | `754d2965a9d5` | Required |
| `mascot_resting_night.jpeg` | `resting` | night | JPEG RGB | 2048 × 2048 | 1,109,356 | `#161813` | `9301b06ce420` | Required |
| `mascot_contact_sheet.png` | — | — | PNG RGB | 1440 × 1170 | 1,009,160 | white gutters | `8a789bc38728` | Reference only; **do not** ship |

Target tokens for later matching: Day `#F7F4EF` `(247, 244, 239)`, Night v3 `#101413` `(16, 20, 19)`. Day sources sit a little warmer/darker (~`#F6EFE6`); night sources a little lighter/olive (~`#161813`–`#171915`).

No individual file was missing for a state that appears on the contact sheet, so **nothing was cropped from the sheet**. The 2048 × 2048 JPEGs are the masters.

## Night variants added later

The five night variants missing from the first import were made in Gemini from each day master, with `mascot_idle_night` as the style reference. Luka approved adding them on 25 Nov 2026. In privacy and reading, the belly and the book come out slightly darker than in the day versions.

| File | State | Mode | Format | Size | Bytes | Median bg | SHA-256 (12) | Status |
|---|---|---|---|---|---:|---|---|---|
| `mascot_blink_night.jpeg` | `blink` | night | JPEG RGB | 2048 × 2048 | 1,417,106 | `#181A17` | `0d359fa78f90` | Required (Gemini-generated from the day master + idle_night style, 25 Nov 2026) |
| `mascot_wave_night.jpeg` | `wave` | night | JPEG RGB | 2048 × 2048 | 1,426,904 | `#171916` | `72312ae0a0b3` | Required (Gemini-generated from the day master + idle_night style, 25 Nov 2026) |
| `mascot_privacy_night.jpeg` | `privacy` | night | JPEG RGB | 2048 × 2048 | 1,222,069 | `#171916` | `47db6222b63f` | Required (Gemini-generated from the day master + idle_night style, 25 Nov 2026) |
| `mascot_searching_night.jpeg` | `searching` | night | JPEG RGB | 2048 × 2048 | 1,263,885 | `#181A17` | `c3ae2249f6be` | Required (Gemini-generated from the day master + idle_night style, 25 Nov 2026) |
| `mascot_reading_night.jpeg` | `reading` | night | JPEG RGB | 2048 × 2048 | 1,365,102 | `#181A17` | `40d12100b471` | Required (Gemini-generated from the day master + idle_night style, 25 Nov 2026) |

All 16 required files (8 states, day and night) are now present. Optional `peek` day/night is still absent; Session 11 decides whether it's needed.

## Curation notes for Session 11

- **`blink` twin:** `mascot_blink_day` is the eyes-closed partner of `mascot_idle_day`, but it may **not** be a pixel-identical twin (mouth and brushwork look slightly different). The spec requires 1:1 alignment except eyelids for the `0.12 s` crossfade. Verify and, if needed, rebuild `blink` from `idle` by closing only the eyelids.
- **Soft gouache edges:** Auto-cutout can leave fringe on `#101413`. Prefer a careful matte; check both Day `#F7F4EF` / `#FCFBF8` and Night `#101413` / `#161B1A`.
- **Sleeping z-dots:** The sleeping art already paints small drifting dots. The SwiftUI contract also draws subtle drift marks in code — decide whether to keep, mask, or drop the painted dots so they do not double up.
- **Git LFS:** The repo has **no** `.gitattributes` and LFS is not configured. These binaries are stored as regular Git blobs (~14.0 MB total). Do not introduce LFS in Session 11 unless the founder asks.

## Completeness checklist (spec §7)

- [x] Character direction locked (gouache hedgehog 02) and all delivered states are the same character
- [ ] Transparent edges / 1024 PNG masters / catalog budget — **Session 11**
- [ ] Exact `blink` pixel twin — **verify in Session 11**
- [x] All required night variants present (5 added from Gemini)
- [ ] Optional `peek` — **Session 11 decision**
