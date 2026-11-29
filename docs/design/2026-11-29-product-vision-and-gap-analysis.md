# Product Vision & Gap Analysis — "Is my baby okay?" (2026-11-29)

> **Status:** Accepted (`Founder Decision #16`, [`ADR-029`](../../ios/DECISIONS.md)). Docs-only. Nothing here changes Build #1 or the pre-pilot light freeze (`Founder Decision #13`).
> **Read with:** [`FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) · [`2026-11-27-calm-ai-companion-v120.md`](2026-11-27-calm-ai-companion-v120.md) · [`ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md`](../../ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md)

## 1. The founder's vision (plain words)

A first-time mom (originally: the founder's sister) keeps asking the same questions at 3 a.m.: *How long did the baby sleep? When did the baby eat? When should the baby eat or sleep next? Was that enough? Is this normal?*

Mali Ritam should be a **gentle guide that reassures**. It should feel like the Apple Fitness/Health experience, but soft:

1. **Track** feeding, sleep, and diapers with almost no effort.
2. **Understand**: show how the baby's day compares to what research says is typical for this age, and explain *why* babies do what they do (twitching in sleep, cluster feeding, crying), with real citations.
3. **Ask**: a paid AI companion that reads the last 1–2 weeks of the baby's rhythm and answers a worried question with research-grounded, calm, non-medical guidance and a clear "when to call the pediatrician".
4. **Learn**: a small library on what is good for a baby from birth to 3 years (feeding, sunlight, bonding, the parent's own rest).

Inspiration: the scientific approach seen in documentary research on infant development (NYU / University of Iowa labs, e.g. Blumberg on sleep twitches). We never use Netflix branding.

**Positioning:** *Mali Ritam tells you what's normal, shows you why, and tells you when to call someone.* No competitor owns calm, science-backed reassurance. Others own prediction (Huckleberry, Napper), plain logging (Nara, Baby Tracker), ad-heavy content (BabyCenter, What to Expect), or hardware monitoring (Owlet, Nanit).

## 2. Honest gap analysis (as of 2026-11-29)

| Pillar | Status | Gap |
|---|---|---|
| **Track** | Strong. Fast capture, Live Activities, widgets, forgiveness/undo, local-only privacy. | None blocking. |
| **Understand** | **Missing.** The copy linter bans "enough sleep" / "all is well", so the app records numbers but never tells a parent whether they are typical. | Core gap. This is exactly the prototype feedback below. |
| **Learn** | Thin. A handful of `Nauka` articles plus safe-sleep and red-flag blocks. | Needs a large, cited, human-reviewed library, 0–12 months first. |
| **Ask** | Designed (`ADR-028`, `v1.2.0`), not built. | Pricing did not cover ongoing cost (fixed in `ADR-029`). An EU medical-device classification check is needed. |

**Real-user signal:** The founder's sister used the earlier web prototype. *She liked the logging, but wanted to know "is it OK?"* This confirms that **Understand** is the missing pillar, not more tracking polish.

**Process risk:** Engineering and planning are far ahead of user learning. The most valuable next input is Wave 1 usage (sister first), measured by one question: *"Did the app make you calmer?"*

## 3. Decisions (Founder Decision #16)

### 3.1 Reassurance = age ranges + source (never verdicts)

Allowed pattern (Layer 2: factual, cited, comparative):

> **Spavanje danas: 14 h 20 min.** Bebe od 0–3 meseca obično spavaju 14–17 h u 24 h (NSF, 2015).
> **Sleep today: 14 h 20 min.** Babies 0–3 months commonly sleep 14–17 h in 24 h (NSF, 2015).

Rules:

- Always show **the baby's number, the published range, and the source**. The range is computed from logged data only.
- Below or above the range is shown neutrally: *"Below the commonly reported range. Here is what that often means, and when to ask your pediatrician."* It never uses alarm colors or red, and is never framed as a failure.
- **Still banned:** verdicts ("healthy", "all is well", "enough milk", "perfect"), scores (no 0–100 sleep or feed score), streaks, targets, and push alarms.
- Sparse logging shows *"Not enough entries today to compare"* and never a fake low number.
- Every range ships only after a human pediatrician / *patronažna sestra* sign-off (same gate as `Nauka`).

Candidate ranges, to be verified by the clinical reviewer before any copy ships:

| Signal | Candidate source |
|---|---|
| Total sleep per 24 h by age | NSF 2015 (0–3 mo 14–17 h; 4–11 mo 12–15 h); AASM 2016 (4–12 mo 12–16 h; 1–2 y 11–14 h) |
| Feeds per 24 h (newborn) | AAP: commonly 8–12 |
| Wet diapers per 24 h (after the first week) | AAP / lactation guidance: commonly 6+ |
| Typical awake stretch by age | Evidence is weaker. Only show if the reviewer accepts a source, phrased "often", never as a rule |

### 3.2 "When next?" = passive line, never an alarm

The sister's original problem was *"when should the baby eat/sleep next?"*. Answer it on `Početna` with a passive, dismissible line, e.g. *"Budna 1 h 10 min · bebe ovog uzrasta često postanu pospane posle 60–90 min."* This uses zero notifications, zero countdowns and zero prediction claims. `ADR-023`'s ban on wake-window **alarms** stays in force.

### 3.3 Feeding content supports every path

`Nauka` covers breastfeeding benefits and latch help, safe formula and combination feeding, and bonding/skin-to-skin for every family. No ranking of parents, no shame. Content about the parent's stress must be framed as **support for the parent** ("you deserve rest; here is help"), never as "your stress harms the baby".

### 3.4 Learn library scope

- **0–12 months first.** Toddler content (12–36 months: solids, language, tantrums, milestones) waits until infant content proves itself.
- Target is a large, cited library built incrementally. Each card carries inline peer-reviewed citations, a non-medical reminder, and human review before shipping.
- The library is also the **grounding corpus** for the AI companion. Library before AI.

### 3.5 AI companion = separate small subscription

- Amends `ADR-028` §2: core logging stays free forever and `Mali Ritam Pro` stays a one-time purchase. The **live AI companion becomes its own low-priced monthly/yearly subscription**, because each question has an ongoing server/model cost. Prices are set later in App Store Connect.
- The 24 offline pediatrician-signed Panic Decoder cards stay **free forever**. Their night-time usage in Wave 1/2 is the demand test for the AI.
- The model is chosen at build time (the worker keeps it swappable). The idea pitch named "Gemini 2.5 Flash", but that is not a commitment.
- **Before any EU release of the AI:** one paid consultation with an EU medical-device regulatory specialist on whether log-aware answers fall under EU MDR Rule 11. This is a human-only gate.
- Everything else in `ADR-028` (non-conversational card, emergency hard-stop, no prompt storage, consent screen) stays unchanged.

## 4. Sequencing (no change to Build #1)

1. **Now:** Build #1 → founder iPhone → Wave 1 (sister first). Ask "Did it make you calmer?" and "Which number did you want explained?"
2. **Post-pilot (with Ritam Concept C, `Founder Decision #15`):** Spec and build *Understand* (§3.1–3.2) plus the first reviewed batch of ranges and feeding cards.
3. **`v1.1`:** Pro (one-time) as planned.
4. **`v1.2`:** Panic Decoder (free), then the AI subscription once the demand signal and the regulatory check are both green.

## 5. Open items (human-only)

- Clinical reviewer to confirm every range in §3.1 and the awake-stretch source.
- Serbian proofreader for the new range phrasing.
- EU MDR consultation before the EU AI launch.
- AI subscription price point (decide when `v1.2` is specced).
