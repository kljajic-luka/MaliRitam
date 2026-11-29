# Baby Sensing Horizon — "The feedback a baby can't speak" (2026-11-29)

> **Status:** Direction accepted (`Founder Decision #21`, [`ADR-033`](../../ios/DECISIONS.md)); started as an exploration brainstorm. Docs-only. Zero change to Build #1, `v1.1`, or `v1.2` scope. Any spec or code still needs its own plan and approval.
> **Read with:** [`2026-11-29-product-vision-and-gap-analysis.md`](2026-11-29-product-vision-and-gap-analysis.md) (`Founder Decision #16`) · [`2026-11-27-calm-ai-companion-v120.md`](2026-11-27-calm-ai-companion-v120.md) · [`ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md`](../../ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md)

## 1. The idea (founder's words, condensed)

A third-party smart device worn by the baby (sock, band, clip) streams signals like an Apple Watch does: heart rate, oxygen, movement, skin temperature. **Mali Ritam is the "Apple Fitness" for that device.** It turns raw signals into the feedback a baby cannot speak: *How was the night? Is the baby well rested? Hungry soon? Settled or unsettled?*

The long-horizon goal: close the gap between what a mom **feels she should know** and what a pre-verbal baby can tell her.

## 2. Founder calls from the brainstorm (2026-11-29)

| Question | Answer |
|---|---|
| Core job of device data | **Reassure + insight.** Trends, sleep quality, "how was the night", pattern hints. **No alarms.** Stay non-clinical. |
| Hardware path | **Integrate third-party devices** (HealthKit / Bluetooth / vendor API if allowed). No own hardware for now. |
| Privacy (vendor cloud vs on-device) | **Decide after research.** On-device is preferred by default (`"Data Not Collected"`), but the research decides what's possible. |
| Extra (non-wearable) signals in scope | **Cry sound analysis**, **smart diaper**, **room sensors**, **smart bottle / scale**. |

## 3. Expanded concept

**"Translator, not monitor."** The device and sensors do the measuring. Mali Ritam turns the measurements, plus what the parent logs, into one calm, factual sentence plus research context (Layer 1 + Layer 2). It never sounds an alarm or gives a verdict.

Example outputs (illustrative, unvalidated):
- *"Slept 2 h 10 min. Most of it was calm, quiet sleep. Settled within ~5 min."*
- *"Restless for 15 min before the last 3 feeds. At this age, many babies show this before feeding (source)."*
- *"Awake 1 h 40 min. Published awake windows at 3 months: ~1–2 h (source)."*
- *"The nursery was 25 °C last night, a bit above the commonly recommended range (source)."*

### Signal → insight map (hypotheses to validate)

| Signal | Source | Plausible insight | Confidence (pre-research guess) |
|---|---|---|---|
| Movement + heart rate | Wearable | Sleep/wake, duration, night wakings, auto-logged sleep | High |
| Heart-rate variability + movement | Wearable | Active vs quiet sleep (infant REM/NREM); ties to sleep-twitch science already in `Nauka` | Medium |
| HR / SpO₂ / skin temperature | Wearable | Trend only, **never shown as an alert** | Device-dependent; regulated |
| Restlessness pattern + time since feed | Wearable + log | "Often hungry around now" (pattern, not detection) | Low–medium |
| Cry audio | Phone mic, on-device ML | Cry type hint (hunger / tired / discomfort) | Contested in the research literature |
| Wet/dirty | Smart diaper | Auto diaper log, hydration-pattern context | Medium (products come and go) |
| Temp / humidity / noise / light | Room sensor | Sleep-environment context | High |
| Volume / weight | Smart bottle / scale | Auto feed volume, growth trend | High where hardware exists |

### Hard tensions to resolve
1. **Privacy vs vendor clouds.** Most baby wearables send data through the vendor's cloud. Today the app has zero network calls and is "Data Not Collected." Options: local only (HealthKit / Bluetooth), opt-in vendor cloud with a clear disclosure, or skipping devices that can't do local.
2. **Clinical line.** Vital-sign alerts are medical-device territory (FDA, EU MDR). Showing HR or SpO₂ numbers at all may count as making a claim. Pediatric guidance (AAP) says not to use home monitors to reduce SIDS risk, so we must **never** imply safety monitoring.
3. **Anxiety.** False alarms and "numbers watching" can make parents more anxious. Every insight must reduce worry. The existing bans on streaks, scores and alarms apply in full.
4. **Accuracy.** Cry-type and hunger inference is scientifically weak. Anything shown needs published validation or has to be framed as a "pattern you might notice."

## 4. Open questions for research
See the deep research prompt in Appendix A. It is self-contained and can be pasted into an external research engine with no repo access.

## 5. Research outcome (2026-11-29)

Digest: [`../research/2026-11-29-infant-sensor-feasibility-digest.md`](../research/2026-11-29-infant-sensor-feasibility-digest.md) (full PDF alongside it).

**Short version:** the baby vital-sign wearable path is closed for 2026–2027. No vendor offers local or open data access, the FDA, EU MDR and ALIMS treat infant vital-sign display as a medical device, and "cry translation", hunger and mood detection don't hold up scientifically. The realistic path that respects our privacy and copy rules is **"Nursery & Rhythm sense-making"**:

| Phase | What | Hardware | Privacy |
|---|---|---|---|
| 1 | Nursery temp, humidity and light context on each logged sleep; 10-second white-noise loudness check; optional nap cry-onset listener (onset times only, no audio kept); the baby's own 7-day bands beside published ranges | HomeKit/Matter sensors, RuuviTag, iPhone mic | 100% on-device, "Data Not Collected" |
| 2 | Local Bluetooth baby scale; CSV import from other trackers | Beurer BY 90 (after a protocol check) | On-device |
| 3 (2028) | Optional EU Data Act sleep-timing summaries from camera or mat vendors, never vitals | Vendor partnership | Opt-in cloud module, consent-gated |

**Recommendation (Claude, for the founder to decide):** accept the shift from "baby wearable" to "nursery & rhythm sense-making". Record a firm red line: **no infant vital-sign display, illness, pain or mood inference, and no cry translation**. Place Phase 1 after `v1.2`. Still open: whether the cry-onset listener feels calm or intrusive to real moms (test it in the pilot interviews).

## 6. Next step (when the founder chooses)
1. ✅ Decided 2026-11-29 (`Founder Decision #21`, `ADR-033`). Quiet Listener: test with pilot moms first.
2. Before any code: verify the digest's key regulatory and study claims against primary sources.
3. Keep this post-`v1.2`. Nothing in the pilot or Build #1 changes.

---

## Appendix A — Deep research prompt (copy-paste, context-free)

```text
# CONTEXT (you have no other context — read this first)

I am building "Mali Ritam" (English: "Little Rhythm"), a native iOS app for
parents of babies aged 0–36 months, launching first in Serbia (Serbian +
English) and later the EU and US. Today the app lets parents log feeding
(breast, bottle, formula, combination), sleep and diapers with one tap. It
shows the baby's day compared with published age ranges for babies that age
(e.g. National Sleep Foundation total-sleep ranges), each with a source.
There is a library of peer-reviewed infant-development science (e.g. Mark
Blumberg's work on sleep twitches) and a planned AI companion that answers
worried questions calmly and non-medically.

Product principles (hard constraints):
- Privacy-first, local-first: all data stays on the phone; zero analytics or
  third-party SDKs; Apple App Store label "Data Not Collected". Only Apple
  frameworks (HealthKit, Core Bluetooth, Core ML, SoundAnalysis, etc.) are
  allowed in the app.
- Strictly NON-CLINICAL: we show factual observations plus peer-reviewed
  context. We never diagnose, never give medical advice, never sound alarms,
  never use scores/streaks/guilt. Goal is to REDUCE parental anxiety.
- Calm, reassuring tone, like Apple Fitness/Health but gentle.

# THE IDEA TO RESEARCH

Long-term, I want Mali Ritam to be the "Apple Fitness app" for a THIRD-PARTY
smart device worn by the baby (sock, band, clip, etc.) plus other sensors.
The device measures (heart rate, oxygen saturation, movement, skin
temperature, etc.); my app turns that data plus the parent's logs into the
feedback a pre-verbal baby cannot give: How was the baby's sleep? Is the baby
well rested or should they sleep more? Are they likely hungry soon? Are they
settled, unsettled, uncomfortable? Founder decisions so far: (1) reassurance
and insight only — no safety alarms; (2) integrate existing third-party
hardware, not build our own; (3) the privacy path (on-device vs vendor
cloud) will be decided based on your findings; (4) also in scope: cry sound
analysis via the phone microphone, smart diapers, nursery room sensors
(temperature, humidity, noise, light), and smart bottles / baby scales.

# RESEARCH QUESTIONS (answer each with sources; cite peer-reviewed papers,
# regulatory documents, official developer docs; date every claim)

1. DEVICE LANDSCAPE (current as of late 2026)
   For every notable infant wearable and sensor (e.g. Owlet Dream Sock /
   BabySat, Masimo Stork, Nanit + Breathing Wear, Miku, Cubo Ai, Sense-U,
   Snuza, Angelcare, smart diapers, smart bottles, smart scales, nursery
   environment sensors), build a table: what it measures, form factor, price,
   markets (US/EU/Serbia availability), regulatory status (FDA clearance /
   De Novo / 510(k), CE/EU MDR class), and whether it is still sold.

2. DATA ACCESS — THE DECISIVE QUESTION
   For each device: Is there a public or partner API/SDK? HealthKit write
   support (which data types)? Open Bluetooth LE profile or documented
   protocol? Data export (CSV, etc.)? Does data pass through a vendor cloud,
   and can it be read locally on the iPhone without the cloud? Terms of
   service limits on third-party apps? Any partnership programs? Also:
   what does Apple HealthKit support for infants or dependents (can a
   parent's iPhone hold a separate child health profile)? Can Apple Watch
   or other mainstream wearables be used on infants at all (and should they
   not)?

3. WHAT CAN SCIENCE ACTUALLY INFER FROM THESE SIGNALS IN INFANTS?
   Rate evidence strength (strong / moderate / weak / none) with key studies
   for inferring, in 0–36-month-olds:
   a. sleep vs wake, sleep duration, night wakings (actigraphy, HR);
   b. active vs quiet sleep (REM/NREM) from HR, HRV, movement;
   c. sleep quality / "well rested" / sleep debt;
   d. hunger or feeding readiness (from movement, HR, time since feed,
      cry acoustics);
   e. discomfort, pain, distress, mood or temperament;
   f. illness onset (fever trend, HR changes) — note regulatory risk;
   g. cry-type classification (hunger vs tired vs pain) — evaluate the
      published accuracy and critiques of "cry translator" claims;
   h. effect of nursery temperature, humidity, noise, light on infant sleep.
   Also: normal ranges for infant HR, respiratory rate, SpO2 by age.

4. REGULATORY BOUNDARY (US FDA, EU MDR / MDCG 2019-11, Serbia ALIMS)
   Where exactly is the line between a "general wellness" app and Software
   as a Medical Device when it displays third-party infant vital-sign data?
   Is merely SHOWING HR/SpO2 trends a medical claim? What happened with the
   FDA's 2021 warning letter to Owlet and its later clearances — what
   lessons apply to an app that reads such data? What wording is safe vs
   unsafe? How does the EU AI Act affect ML-based inference on infant data?

5. SAFETY & PEDIATRIC GUIDANCE
   AAP and European pediatric positions on consumer infant monitors (SIDS,
   false reassurance, false alarms). Evidence on whether monitors increase
   or decrease parental anxiety and sleep. Design principles that make
   such data reassuring rather than anxiety-inducing.

6. PRIVACY & LAW
   GDPR special-category health data of a child, consent by parent, data
   minimisation, vendor cloud transfers outside EU; COPPA relevance; App
   Store rules for HealthKit and health data. Which architecture (on-device
   only vs opt-in vendor cloud) is feasible for each device family?

7. ON-DEVICE ML FEASIBILITY
   Can cry classification, sleep staging, or pattern detection run fully
   on iPhone (Core ML / SoundAnalysis)? Available public datasets (e.g.
   Donate-a-Cry, Baby Chillanto, others) and their licenses/quality.

8. COMPETITORS & GAPS
   Which apps already aggregate infant sensor data into insights (Owlet app,
   Nanit Insights, Huckleberry, Napper, etc.)? What do parents praise and
   complain about (app-store reviews, forums)? Where is the unmet need for
   "the feedback a baby can't speak"?

# DELIVERABLE FORMAT

1. Executive summary (one page): what is realistically possible in 2026–2028.
2. Device × data-access matrix (table) with a "recommended first
   integration" and why.
3. Signal → insight matrix with evidence strength and regulatory risk
   (green = safe wellness observation, yellow = careful wording,
   red = medical device territory / do not build).
4. Recommended privacy architecture with trade-offs.
5. Exact example wording for 10 insights that stay non-clinical and calm,
   plus 5 examples of wording to avoid.
6. Phased roadmap (MVP integration → richer insights), with open risks.
7. Full reference list with links and access dates. Flag anything you
   could not verify, and distinguish marketing claims from peer-reviewed
   evidence.
```
