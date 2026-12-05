# Living hedgehog motion (FD #28)

Design-only outputs of the motion session (`2026-12-05`). No app code lives here.

| What | File |
|---|---|
| Final spec (chosen variants, SwiftUI/Metal recipes, widgets, budgets, PR plan) | [`docs/design/2026-12-05-living-hedgehog-motion-spec.md`](../../../docs/design/2026-12-05-living-hedgehog-motion-spec.md) |
| All variants with exact maths (A1–E3) | [`VARIANTS.md`](VARIANTS.md) |
| Motion lab (HTML/WebGL, real art; published as a private claude.ai artifact) | [`lab/`](lab/) |
| Google Veo / Flow prompt pack (3 stills + 2 clips) | [`VEO_PROMPT_PACK.md`](VEO_PROMPT_PACK.md) |
| 16:9 first/last-frame plates for Flow (R1 sitting, S1 curled) | [`frames/`](frames/) |
| Intake result (PR M4): chosen takes, every check, bytes per item, budget | [`manifest.json`](manifest.json) |
| Founder review sheet: N1/N2/N3 day + night, widget stills, every K2/K3 frame | [`contact_sheet.jpg`](contact_sheet.jpg) |
| Art intake for the new stills and clips (+ tests) | [`scripts/mascot/process_motion_clips.py`](../../../scripts/mascot/process_motion_clips.py), [`test_process_motion_clips.py`](../../../scripts/mascot/test_process_motion_clips.py) |
| Rebuild the lab's WebP copies of the shipped art | [`scripts/mascot/build_motion_lab_assets.py`](../../../scripts/mascot/build_motion_lab_assets.py) |

## Run

```bash
pip install pillow-heif                                        # dev machine only
python3 scripts/mascot/test_process_motion_clips.py            # pipeline tests (Linux)
python3 scripts/mascot/build_motion_lab_assets.py --check      # lab copies match the catalog
python3 scripts/mascot/process_motion_clips.py --src <raw> --check   # score Veo/Flow takes, write nothing
# <raw>: the FD #28 drop is on branch art/build1-raw (see the script docstring)
```

The lab is plain static files: open `lab/index.html` through any local web server, or the published artifact. The lab's `model.js` and `render.js` mirror `VARIANTS.md` §0 exactly; change both together.
