# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Codemagic workflow](../codemagic.yaml)

- **Handoff:** 2026-11-29 · One-time Product Owner iPhone preview · branch `codex/one-off-iphone-sideload`, based on `origin/main` at `4df1c73`
- **Scope:** Manual Codemagic `ios-sideload` workflow, unsigned app-only iPhone build with its own bundle identifier, followed by Windows signing for a personal test with made-up data. The artifact is `MaliRitam-Trial-unsigned.ipa`.

## Verification

- **PASS:** Workflow YAML and embedded Bash parse successfully.
- **BLOCKED (needs Mac/device):** Build and device launch depend on Codemagic access and the physical iPhone.

## Next Single Mission

- Run `Mali Ritam Trial — Unsigned iPhone IPA` in the existing Codemagic project on this branch. Verify the artifact, then sign and install it on the Product Owner's iPhone for the approved one-time preview.
