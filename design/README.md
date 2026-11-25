# `design/` — Design Specifications & Non-Code Asset Pipeline

This directory holds design briefs, prompt packs, curation checklists, and raw incoming creative handoffs for **Mali Ritam / Little Rhythm** (`ADR-024` Calm Premium v3).

- **What lives here:** Spec docs (`design/mascot/README.md`) and raw founder deliveries (`design/mascot/incoming/`, **not** shipped directly into the app bundle).
- **What does NOT live here:** Compiled `Assets.xcassets`, SwiftUI code, or third-party animation runtimes (Lottie/Rive/GIF).
- **Lane Ownership:**
  - **Account C (Governance / Docs):** Owns `design/**` documentation, specifications, prompt packs, and asset curation checklists.
  - **Account A (iOS UI):** Owns converting curated deliveries from `design/mascot/incoming/` into `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/*.imageset` and building SwiftUI-native views/animations (Session 11).
- **Canonical Design Contract:** [`ios/DECISIONS.md`](../ios/DECISIONS.md) (`ADR-024`) and [`ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`](../ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md).
