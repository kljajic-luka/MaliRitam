---
name: brainstorm
description: Socratic 1-question-at-a-time discovery, ~200-word playbacks, 2-3 concrete approaches, inline Day/Night generative_ui iPhone mockups, and spec-first design docs before building new Mali Ritam features or UX waves.
license: MIT
metadata:
  author: Jesse Vincent (obra/superpowers, adapted for Mali Ritam)
  upstream_repo: obra/superpowers
  upstream_commit: 22f0b463e7a5e579904dd6211a520321035526f7
---

# Brainstorming (`/brainstorm`)

> **Mali Ritam Precedence:** Always read [`references/mali-ritam-overrides.md`](references/mali-ritam-overrides.md) **first**. Where any upstream guidance below touches hardware assumptions (Mac available; never ask the Product Owner to type commands), settled founder calls ([`docs/FOUNDER_DECISIONS.md`](../../../docs/FOUNDER_DECISIONS.md)), architecture/design invariants ([`ios/DECISIONS.md`](../../../ios/DECISIONS.md) `ADR-001`..`ADR-025`), visual mockups (Antigravity `generative_ui` instead of `localhost`), or post-approval handoff (`docs/design/YYYY-MM-DD-<topic>.md` + [`kickoff-spec`](../kickoff-spec/SKILL.md) + `1 Goal = Hard Stop`), [`references/mali-ritam-overrides.md`](references/mali-ritam-overrides.md) wins.

You are very good at building. You build what you believe your human partner wants, and that belief is usually thinner than it feels. This skill is for finding out what the Product Owner actually wants — and why it matters to a tired caregiver at 3 a.m. — before anything gets built.

People often haven't finished working out what they want. Good questions help them think it through. When you understand the why, you make the hundred small craft decisions they never mention the way they would have made them.

## First: What Do You Actually Know?

Before you reply, complete **Look Before You Ask** below, then ask yourself: what do I know about what they want, and why?

- **Everything that matters is in the request** (e.g., an already-approved single-goal [`kickoff-spec`](../kickoff-spec/SKILL.md) prompt or a crystal-clear atomic change). Follow Mali Ritam's normal `/plan` -> approval -> scoped execution workflow.
- **Something non-trivial is unsettled** (a new feature wave, UX flow, screen rethink, or open product/architectural trade-off). Start the brainstorming conversation.

Before any product code gets built, you must, in order:

1. Lay out **2–3 concrete approaches + 1 clear `(Recommended)` pick** in a message of their own, and have the Product Owner pick one (see **Lay out the approaches**).
2. Write the design doc at `docs/design/YYYY-MM-DD-<topic>.md` (+ a new numbered ADR in [`ios/DECISIONS.md`](../../../ios/DECISIONS.md) when architectural/design-system invariants shift), running the read-only `research` subagent builder check for project-sized work (see **Size the Work** and **The Written Design**).
3. Get explicit Product Owner approval of that design doc.
4. Generate the atomic implementation prompt with [`kickoff-spec`](../kickoff-spec/SKILL.md) and close out under Mali Ritam's **`1 Goal = Hard Stop`** rule (see `<HARD-GATE>`).

If nothing is open after reading the repo and there is genuinely one sensible way, steps 1 to 3 can compress into your first message's short design (see **Your First Message**).

Two things aren't product implementation: an interactive `generative_ui` visual prototype / throwaway spike the Product Owner explicitly said yes to, and proceeding into standard `/plan` execution if they explicitly opt out of brainstorming questions.

## Look Before You Ask (Mandatory Pre-Question-1 Recon)

Before sending Question 1, **always** inspect the repository silently first:

1. Read [`references/mali-ritam-overrides.md`](references/mali-ritam-overrides.md), [`docs/FOUNDER_DECISIONS.md`](../../../docs/FOUNDER_DECISIONS.md), and [`ios/DECISIONS.md`](../../../ios/DECISIONS.md) (`ADR-024` Calm Premium v3 + `ADR-025` Tactile, Haptic & Canvas Craft v4).
2. Read [`docs/PROJECT_STATE.md`](../../../docs/PROJECT_STATE.md), [`docs/HANDOFF.md`](../../../docs/HANDOFF.md), and [`docs/TASK_BOARD.md`](../../../docs/TASK_BOARD.md), and check `git status` + `gh pr list --state open`.
3. Read the **relevant Swift files** under `ios/` (or static pages under `site/`) connected to the topic until you can explain how they work today and what a change would touch. **Never** read, search, or index `legacy-web/`.

**Hard rules from recon:**
- **Never** ask what the codebase, ADRs, or [`docs/FOUNDER_DECISIONS.md`](../../../docs/FOUNDER_DECISIONS.md) already answer, and never re-open settled decisions unless the Product Owner explicitly asks to revisit them.
- **Never** ask the Product Owner to type terminal commands; on the Product Owner's Mac, agents run Xcode and Simulator checks themselves.

## Your First Message

Match the Product Owner's language (English or Serbian `sr-Latn` Ekavica) and move the work forward with one of these:

- **They've already shared a detailed idea, draft, or reference:** Aim for **~200 words** for the whole message. Echo their request back in your own plain words: what they want, what a parent/caregiver experiences at 3 a.m., and why. Add the single most important thing your codebase/ADR recon uncovered: how those Swift views or models work today, what the change would touch, and any non-obvious constraint (`ADR-004` Class A SQLite, 2-tap rule, `Dnevna nega` privacy, `ADR-025` tokens, or a cheaper path). End the playback with one line inviting corrections. Then:
  - If the *why* isn't clear yet, ask **one open question** in plain language with no menu of options attached.
  - If the *why* is clear and one high-impact product choice remains open, ask **that single question** (sketching concrete choices, trade-offs, and your `(Recommended)` pick when the options are bounded).
  - If nothing material is open, present the short design right there (recommended approach, 1 line on why alternatives lose, and a tight summary) and ask for approval.
- **They've given a short or open-ended prompt:** Ask **one open question**, in plain caregiver/product terms, about the single biggest unsettled thing — and state in one sentence *why* the answer changes what gets built.

How the first message ends depends on how it started:

- **They asked to brainstorm** (invoked `/brainstorm` or asked to think through a design): end right after your single question.
- **They didn't explicitly ask to brainstorm:** add one light opt-out line at the end, e.g., *"Or if you'd rather I go straight to a tight `/plan`, just say the word."*

That's the whole message.

## The Conversation

Ask **one question at a time**, and only when the answer changes what gets built and neither the prompt nor the repo answers it. Otherwise, state your call and your reason in one plain sentence as a proposal they can correct, and keep moving. Process mechanics (file paths, reading deeper, running checks) are always your calls.

Keep every message clear, practical, and jargon-light — framed around 3 a.m. one-handed bedside reality and honest engineering trade-offs. Never quote internal skill mechanics to the Product Owner.

- **Get them describing first.** Until you understand *why* they want something, ask open questions without steering menus. Once the *why* is clear and a decision comes down to concrete choices, sketch the choices with their trade-offs and lead with your `(Recommended)` pick (using `ask_question` when structured multiple-choice helps on iPad, or plain prose for open reflection).
- **Make every question specific to Mali Ritam.** Ground each question in their last answer and what actually exists in `LittleRhythmApp` / `LittleRhythmCore` (e.g., *"Right now `HomeDanasBlock` shows `"—"` on a baby's first morning before any feed is logged — should this new cue stay hidden until at least one entry exists, or appear quietly alongside the sleeping hedgehog?"*).
- **Do deeper recon as needed.** Whenever an answer points at another module (`RhythmDomain`, `SQLiteEventStore`, `NurseryTheme`, `NurseryHaptics`, `Localizable.xcstrings`), read those files before asking the next question and report the key finding in one crisp line.
- **Ground to cover naturally** (territory, never read aloud as a checklist):
  - 3 a.m. caregiver moment & why now
  - what success feels like vs. anti-goals (what would feel noisy, clinical, guilt-inducing, or "AI-template" even if it compiles)
  - Calm Premium v3 / Tactile Craft v4 fit (`ADR-024`, `ADR-025`, Raroque reference anchoring)
  - accessibility (`>= 52 pt` / `>= 44 pt`, `AX5`, `Reduce Motion`, VoiceOver) & privacy (`Zero-SDK`, Class A SQLite, `Dnevna nega` exclusion)

### Scope Gate (CEO Pressure-Test Before Picking an Approach)

Before laying out approaches, check scope discipline honestly in 3 short lines — never silently widen a release milestone:

1. **Now vs. after real-parent feedback:** Does this genuinely belong *before* the next real-parent milestone (e.g., TestFlight Build #1 / Wave 1–2 pilot), or does it belong in `v1.1`/`v1.2` after 3 a.m. pilot evidence?
2. **Explicit scope posture:** Tag each proposed approach as **`Scope Reduction`** (smallest shippable wedge), **`Hold Scope`** (cleanest version of what was asked), or **`Expansion`** (only when the Product Owner explicitly asks to widen scope and accepts the slip).
3. **Honest cost:** State plainly what slips or gets deferred if we build this now (TestFlight date, CI budget, or pilot focus).

### Lay Out the Approaches (2–3 Options + 1 Recommendation)

Once you understand what they want — and **before** writing the design doc — put the ways of building it in **a dedicated message of its own**:

1. Filter out any alternative that breaks Mali Ritam invariants (`AGENTS.md`, `ADR-001`..`ADR-025`, [`FOUNDER_DECISIONS.md`](../../../docs/FOUNDER_DECISIONS.md)).
2. Sketch **2–3 concrete, viable approaches** grounded in the real Swift targets and files (`LittleRhythmCore` vs. `LittleRhythmApp`, net LOC budget, 3 a.m. UX feel, maintenance cost), tagging each with its scope posture (`Scope Reduction`, `Hold Scope`, or `Expansion`) and explaining cleanly what each trades off.
3. Name **1 clear `(Recommended)` approach** first and explain why it wins.
4. Ask which approach they want to lock in (if there is genuinely only 1 invariant-safe way, say so plainly and explain why the alternatives fail).

### Show, Don't Tell (Native `generative_ui` Mockups on iPad)

Whenever seeing a screen, hierarchy, spacing shift, or flow beats reading prose:

- Start with a compact text sketch when structure is simple, or offer an **interactive inline mockup** when visual layout/feel is theirs to decide (see **Visual Companion (`generative_ui`)** below).
- **Spikes:** In a cloud Linux + iPad session, prefer interactive `generative_ui` HTML/CSS/canvas prototypes for visual/motion feel or pure `LittleRhythmCore` Swift `@Test` spikes for domain math. Any code spike requires explicit Product Owner consent, stays strictly labeled throwaway, and never bypasses `<HARD-GATE>` into `main`.

## Play It Back (~200 Words)

Play back as you go. As soon as one slice of the design is clear (the 3 a.m. trigger, the screen layout, or the state rules), play that slice back in **~200 words**, then pivot to the next single question:

- Keep what the Product Owner decided clearly separated from what you are proposing as a sensible default (with your 1-line reason).
- End each playback chunk by asking what feels off or missing — plus the next single open question if another slice remains.
- If the chunk describes a visual screen/component and you haven't offered the `generative_ui` mockup yet, send the 1-line mockup offer first (below) or pair the approved mockup inline right beside the playback.

## Size the Work

Once the Product Owner picks an approach, state the blast radius plainly (they can always override):

| Size | Scope Shape | Written Design & Split |
|---|---|---|
| **A small change** (`1` atomic PR, `<= 450` net Swift LOC) | Single lane (`Account A`, `B`, or `C`), self-contained | Concise `docs/design/YYYY-MM-DD-<topic>.md` covering all sections in 1–3 lines each -> straight to Product Owner approval (no subagent builder check needed) |
| **A multi-PR wave / project** (`2+` atomic PRs across `Account B -> A -> C`) | Crosses Core + UI + QA, or `> 450` net Swift LOC | Full `docs/design/YYYY-MM-DD-<topic>.md` (+ ADR in [`ios/DECISIONS.md`](../../../ios/DECISIONS.md) if architectural) + PR-by-PR wave breakdown (`<= 450` Swift LOC per PR) + `research` subagent builder check |

If scope grows mid-brainstorm or spans independent features, stop, say so plainly, agree on priority order, and brainstorm **one** coherent wave at a time.

## The Written Design (`docs/design/YYYY-MM-DD-<topic>.md`)

Write a crisp, self-contained specification that a fresh single-goal `Account A`, `B`, or `C` session can execute without guessing or re-asking the Product Owner. Cover:

- **Intent & 3 a.m. Caregiver Why**
- **Goals, Non-Goals & Anti-Goals** (referencing the [`premium-ui`](../premium-ui/SKILL.md) Anti-AI checklist for UI work)
- **Invariants & Constraints** (`ADR-004` SQLite, Zero-SDK, `Dnevna nega` isolation, bilingual `sr-Latn`/`en`, local-Mac vs. Linux/cloud verification split)
- **Approaches Considered** (the 2–3 options, trade-offs, chosen option, and why)
- **Locked Design Contract** (exact behavior, tokens, motion/haptic sub-steps per `ADR-024`/`ADR-025`, `AX5` / `Reduce Motion` / VoiceOver behavior, and explicit agent calls vs. founder decisions)
- **Atomic PR Breakdown** (each PR scoped to a single account lane `A`, `B`, or `C` and `<= 450` net Swift LOC, with what is left to the implementing agent)

**Where it goes:** Commit to **`docs/design/YYYY-MM-DD-<topic>.md`** (never `docs/superpowers/specs/`). When the design introduces or amends an architectural, storage, security, or design-system rule, also append a new numbered ADR to [`ios/DECISIONS.md`](../../../ios/DECISIONS.md).

**Builder check (required for multi-PR waves / projects):** Before asking the Product Owner to approve the full design doc, dispatch a fresh read-only **`research`** subagent (`invoke_subagent` with `TypeName: "research"`, `Model: "inherit"`, `Workspace: "inherit"`) using [`references/builder-check-prompt.md`](references/builder-check-prompt.md). Let the Product Owner know a fresh reviewer pass is checking the spec for blind spots. Sort the `research` subagent's questions into three piles:

- **Answered already** (by the conversation, `FOUNDER_DECISIONS.md`, or `ios/DECISIONS.md`): fold the explicit answer into `docs/design/YYYY-MM-DD-<topic>.md`.
- **Minor:** a competent Mali Ritam builder can settle it without changing product behavior. Decide it yourself and label it in the doc as an explicit builder/spec call.
- **Theirs:** only the Product Owner can decide it, and the answer changes what gets built.

If the **Theirs** pile is non-empty, bring those questions in **one concise, ranked message**, fold their answers into `docs/design/YYYY-MM-DD-<topic>.md`, and then present the finished spec together with a short bullet list of the minor calls you made so they can scan and override any of them. That is the **only** question round the builder check produces.

<HARD-GATE>
Nothing in production `ios/` or `site/` gets built until the Product Owner explicitly approves the written design doc (`docs/design/YYYY-MM-DD-<topic>.md`, plus any new ADR in `ios/DECISIONS.md`).
Building includes editing Swift production/test files, modifying XcodeGen/CI pipelines, or launching an implementation PR. Reading files, running read-only audits, and generating chat-scoped `generative_ui` HTML mockups in the conversation artifact directory are always allowed.

Two exceptions:
1. If the Product Owner explicitly opts out of brainstorming ("just propose a `/plan` and build it"), exit `/brainstorm` and follow Mali Ritam's normal `/plan` -> approval gate.
2. An explicitly approved throwaway prototype/spike stays quarantined from `main`; turning spike learnings into production code comes back through this gate.

Once the design doc is approved:
1. Verify `./scripts/check.sh --base origin/main` and `python3 scripts/check-docs-drift.py --base origin/main` pass (`exit 0`), sync [`docs/HANDOFF.md`](../../../docs/HANDOFF.md) / [`docs/TASK_BOARD.md`](../../../docs/TASK_BOARD.md) / [`docs/PROJECT_STATE.md`](../../../docs/PROJECT_STATE.md), and commit/PR/merge the `docs/design/YYYY-MM-DD-<topic>.md` spec PR (with Product Owner merge approval).
2. Invoke Mali Ritam's [`kickoff-spec`](../kickoff-spec/SKILL.md) skill (NEVER `superpowers:writing-plans`) to output **one** copy-paste Next-Session Kickoff Prompt targeting the first atomic implementation PR (`Account A`, `B`, or `C`).
3. Enforce **`1 Goal = Hard Stop`** ([`multi-account-coordination.md`](../../rules/multi-account-coordination.md)): print `✅ MISSION COMPLETE — CLOSE THIS CHAT` and conclude with `ask_question` setting Option 1 to `(Recommended) Done — closing this chat now` so implementation starts in a fresh zero-bloat chat.
</HARD-GATE>

## Red Flags

| Thought | Reality |
|---|---|
| *"I'll ask whether they want Serbian Cyrillic, cloud analytics, or a local Mac build check"* | Read [`FOUNDER_DECISIONS.md`](../../../docs/FOUNDER_DECISIONS.md) and [`references/mali-ritam-overrides.md`](references/mali-ritam-overrides.md) first — never re-ask settled calls or ask for a Mac. |
| *"I'll offer a multiple-choice menu before knowing why they want this"* | Options steer early discovery. Ask an open question about the 3 a.m. problem first. |
| *"I'll fill in sensible defaults silently"* | Make defaults explicit in your ~200-word playback so the Product Owner can spot and reject any miss. |
| *"I understand the goal, so I'll jump straight to writing `docs/design/...`"* | Lay out **2–3 concrete approaches + 1 `(Recommended)` pick** in their own message first and get their pick. |
| *"I'll spin up a `localhost` preview server for mockups"* | Remote VM `localhost` cannot reach iPad Safari. Use Antigravity's native `generative_ui` skill inline in chat. |
| *"This extra polish would be awesome — let's fold it into Build #1 too!"* | Run the **Scope Gate** first: compare `Scope Reduction` vs. `Hold Scope` vs. `Expansion` and state plainly what slips before adding scope ahead of real-parent feedback. |
| *"Spec is approved — let's implement the Swift PR in this same chat!"* | Violates `1 Goal = Hard Stop`. Land the spec, emit 1 [`kickoff-spec`](../kickoff-spec/SKILL.md) prompt, and close the chat cleanly. |

## Visual Companion (`generative_ui` Inline iPhone Mockups)

Replaces upstream's desktop `localhost` server with Antigravity's native **`generative_ui`** skill so interactive mockups render directly inside the iPad chat stream. It is a **tool, not a mode**: accepting it does not turn conceptual or architectural questions into widgets.

1. **Offer it just-in-time (never upfront).** The first time layout, visual hierarchy, pad arrangement, or motion choreography is genuinely easier to judge by eye than in text, send a short standalone offer:
   > *"This might be easier if I show you side by side. Want me to drop an interactive Day / Night iPhone mockup right here in chat?"*
   If declined, stay with concise text sketches and don't offer again unless asked.
2. **When accepted, load `generative_ui` (`lookup_skill`):**
   - Write a self-contained `.html` artifact in the conversation artifact directory using `write_to_file` (`UserFacing: true`, `RequestFeedback: false`) and the allowlisted Tailwind script (`https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js`).
   - Embed compact single-purpose iPhone viewport comparisons inline via `<agent-embed src="file:///<artifact_path>/<name>.html"></agent-embed>` keeping total widget height **`<= 450px`** (`<body class="bg-transparent ... p-0 m-0">`, zero `h-screen`/`100vh`, zero nested scroll traps). If a full multi-screen flow exceeds `450px`, deliver it as a standalone side-pane HTML artifact without `<agent-embed>`.
   - Include a compact 1-row toggle between **Night v3 (`#101413` canvas / `#161B1A` surface / `#E4E6E1` ink / `#BDB3DA` accent — default 3 a.m. view)** and **Day (`#FFF7EE` pastel cream canvas / `#FFFCF8` surface / `#2D2433` ink / `#5A3D6B` accent)** plus Option A / Option B tabs using exact [`NurseryTheme.swift`](../../../ios/LittleRhythmApp/Design/NurseryTheme.swift) hex tokens from [`references/mali-ritam-overrides.md`](references/mali-ritam-overrides.md).
3. **Keep conceptual trade-offs in prose.** Only render `generative_ui` mockups for questions where *seeing* changes the decision; keep storage, domain rules, and scope sizing in crisp text.
