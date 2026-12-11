# Mali Ritam / Little Rhythm — Brainstorming Precedence & Overrides

> **Read this file FIRST before applying `/brainstorm`.**
> Whenever any upstream guidance in [`../SKILL.md`](../SKILL.md) conflicts with a rule below or with [`AGENTS.md`](../../../../AGENTS.md) / [`.agents/rules/multi-account-coordination.md`](../../../rules/multi-account-coordination.md), **Mali Ritam project rules win.**

- **Upstream Source:** `obra/superpowers/skills/brainstorming` (`MIT License`, Copyright © 2025 Jesse Vincent — preserved in [`../LICENSE`](../LICENSE)).
- **Pinned Upstream Commit:** `22f0b463e7a5e579904dd6211a520321035526f7` (desktop-only `scripts/server.cjs`, `scripts/start-server.sh`, and `visual-companion.md` intentionally omitted for cloud Linux + iPad Antigravity execution).

## 1. Mandatory Pre-Question-1 Recon (Zero Repeat Questions)

Before sending your **very first message** or asking Question 1, silently read:

1. [`docs/FOUNDER_DECISIONS.md`](../../../../docs/FOUNDER_DECISIONS.md) — **Never** re-open or re-ask already-decided founder calls (`sr-Latn` Ekavica + `en` only, Age Rating `9+`, `Lifestyle` + `Reference`, `FR` excluded pending ANSSI, paid Individual enrollment, `v1.0` free Serbia/Balkans first -> `v1.1` `$9.99`/`€24.99`/`$24.99` `Mali Ritam Pro` + Routine-Only `CKShare`, PostHog/Loops/Canny rejection, Calm Premium v3 + Tactile Craft v4 in Build #1).
2. [`ios/DECISIONS.md`](../../../../ios/DECISIONS.md) (`ADR-001` .. `ADR-025`, paying particular attention to **`ADR-024`** Calm Premium v3 and **`ADR-025`** Tactile, Haptic & Canvas Craft v4) + [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](../../../../docs/design/TACTILE_CRAFT_V4_ROADMAP.md) when touching UI, motion, haptics, or state.
3. [`docs/PROJECT_STATE.md`](../../../../docs/PROJECT_STATE.md), [`docs/HANDOFF.md`](../../../../docs/HANDOFF.md), and [`docs/TASK_BOARD.md`](../../../../docs/TASK_BOARD.md) (+ `git fetch` and `gh pr list --state open`).
4. The **relevant existing Swift / documentation files** under `ios/` or `site/` that the idea touches — **never** read, search, or index quarantined `legacy-web/`.

## 2. Hardware & Communication Reality (Mac available since `2026-12-06`)

- **Mac Available:** The Product Owner works on a **Mac** again, plus an iPad and an iPhone. Spikes and verification may use Xcode, the Simulator and Instruments, run by the agent in a local Mac session. **Never** ask the Product Owner to type terminal commands; agents run them.
- **Verification Split:** Local Mac sessions run `./scripts/check.sh`, Xcode builds and Simulator captures themselves. Linux devboxes run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` and label Mac-only checks `BLOCKED (needs Mac/device)`. Cloud CI (`codemagic.yaml`, GitHub `xcode-27`) stays the merge gate, and physical-device builds still ship via `.github/workflows/testflight-upload.yml` -> TestFlight.
- **Language & Framing:** Match the Product Owner's session language (English or Serbian `sr-Latn` Ekavica). Keep questions, ~200-word Playbacks, and trade-offs practical and jargon-light — anchored around what a sleep-deprived parent experiences one-handed at **3 a.m.** vs. crisp engineering blast radius.
- **Session PII Hygiene ([`pii-session-hygiene.md`](../../../rules/pii-session-hygiene.md)):** Never ask for or paste real parent emails, screenshots containing real baby names or `Dnevna nega` notes, or decrypted `.mrbak` backups.

## 3. Non-Negotiable Architecture, Privacy & Copy Boundaries

Automatically filter out any approach that violates these invariants before presenting options:

- **Zero Third-Party SDKs (`ADR-001`):** Apple frameworks only; zero analytics, crash-reporting, ad, or animation SDKs (no Lottie/Rive); zero outbound network calls in `v1.0`; preserve Apple `"Data Not Collected"`.
- **Class A Primary SQLite (`ADR-004`, `ADR-017`, `ADR-021`):** Primary SQLite stays exclusively in private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into the App Group container; locked-screen intents use the sanitized `< 4 KB` `WidgetProjection.json` and atomic `PendingIntentOps.jsonl` spool.
- **Private `Dnevna nega` Isolation (`Guideline 1.4.1` & `5.1.3(ii)`):** User-facing `"Dnevna nega"` / `"Lična beleška"` (internal `'medication'` enum preserved for backwards compatibility) stays strictly local and excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, Live Activities, and future `v1.1` `CKShare` sync.
- **Bilingual Non-Clinical Copy ([`copy-and-privacy-guardrails.md`](../../../rules/copy-and-privacy-guardrails.md)):** Strict `sr-Latn` (Ekavica) + `en` parity, gender-neutral baby copy, 3-layer non-clinical split (zero diagnosis/dosing, peer-reviewed citations in `Nauka`), sparse `"—"` honesty, and zero streaks/targets/guilt/sentiment-gated review prompts.
- **Calm Premium v3 & Tactile Craft v4 (`ADR-024`, `ADR-025`, [`premium-ui`](../../premium-ui/SKILL.md)):** Preserve the 2-tap save rule, `>= 52 pt` primary logging pads (`>= 44 pt` secondary controls), `0 ms` modal commit-and-dismiss, floating Liquid-Glass thumb-zone Undo pill, audio-safe `playsHapticsOnly = true` haptics with `21:00–07:00` Nightstand clamp, `AX5` reflow, and `Reduce Motion` fallbacks.

## 4. Antigravity Native `generative_ui` Visual Companion (No `localhost` Server)

Upstream `superpowers` spawns a local Node HTTP server (`scripts/server.cjs` + `start-server.sh`). **Never start a `localhost` server** — remote Linux VM `localhost` ports are unreachable from the Product Owner's iPad Safari, and desktop server scripts are intentionally omitted.

Instead, when visual comparison helps decide layout, hierarchy, or flow:

1. **Offer just-in-time** in its own short message:
   > *"This might be easier if I show you side by side. Want me to drop an interactive Day / Night iPhone mockup right here in chat?"*
2. **Lookup & follow `generative_ui`:** Call `lookup_skill` for `generative_ui`, create a self-contained `.html` artifact (`UserFacing: true`, `RequestFeedback: false`) using the allowlisted `https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js` script, and embed compact single-purpose mockups inline via `<agent-embed src="file:///<artifact_path>/<name>.html"></agent-embed>` (`<= 450px` tall, `<body class="bg-transparent ... p-0 m-0">`, zero `100vh`/`h-screen`, max 1 compact control row such as a **`Noć #101413` / `Dan #FFF7EE`** toggle or Option A/B switch; use a standalone artifact without `<agent-embed>` if multi-screen height `> 450px` is needed).
3. **Exact [`NurseryTheme.swift`](../../../../ios/LittleRhythmApp/Design/NurseryTheme.swift) Palette Inside Mockup Frames:**
   - **Night v3 (`Noćni mir` — default 3 a.m. test):** Canvas `#101413`, surface `#161B1A`, elevated `#1D2422`, hairline `#2C3532`, primary ink `#E4E6E1`, secondary ink `#A3AEA7`, dusty lavender accent `#BDB3DA`, tints `Feed #2A2420`/`#E5C3A6`, `Diaper #1F2A25`/`#A9C2AE`, `Sleep #24222E`/`#BDB3DA` (`ADR-031`).
   - **Day (softened Pastel, `ADR-031`):** Canvas `#FFF7EE`, surface `#FFFCF8`, elevated `#F7EDE1`, hairline `#E6D8CA`, primary ink `#2D2433`, secondary ink `#5E5168`, plum accent `#5A3D6B`, tints `Feed #FBE6DA`/`#8A3F1F`, `Diaper #E1EFE7`/`#1F5B45`, `Sleep #ECE8F5`/`#4B3F78`, `Delight #FBF0CC`/`#6B4E00`.

## 5. Design Artifacts, `<HARD-GATE>` & Single-Goal Closeout

- **Canonical Spec Path:** Commit approved brainstorm design docs to **`docs/design/YYYY-MM-DD-<topic>.md`** (never `docs/superpowers/specs/`). When a brainstorm locks or supersedes an architectural, storage, security, or design-system invariant, also append a new numbered ADR in [`ios/DECISIONS.md`](../../../../ios/DECISIONS.md) (never silently rewrite accepted ADRs).
- **Builder Check via `research` Subagent:** For project-sized designs, run [`builder-check-prompt.md`](builder-check-prompt.md) via `invoke_subagent` (`TypeName: "research"`, `Model: "inherit"`, `Workspace: "inherit"`) before presenting the final design doc for approval.
- **Post-Approval Handoff (`kickoff-spec` + `1 Goal = Hard Stop`):** Never invoke `superpowers:writing-plans`. Once the Product Owner approves `docs/design/YYYY-MM-DD-<topic>.md`:
  1. Commit the design doc (+ ADR / living docs sync if in an `Account: C` planning/spec PR), run `./scripts/check.sh --base origin/main` and `python3 scripts/check-docs-drift.py --base origin/main`, open/merge the spec PR once approved.
  2. Invoke Mali Ritam's [`kickoff-spec`](../../kickoff-spec/SKILL.md) skill to emit **1 copy-paste Next-Session Kickoff Prompt** (`Account A|B|C` + exact blast-radius fence + EARS requirements + boundary test matrix) for the first atomic implementation PR (`<= 450` net Swift LOC).
  3. Close out cleanly under the **`1 Goal = Hard Stop`** rule (`✅ MISSION COMPLETE — CLOSE THIS CHAT` + `ask_question` Option 1 = `(Recommended) Done — closing this chat now`).
