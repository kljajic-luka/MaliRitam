# Infant Sensor Feasibility — Research Digest (2026-11-29)

> **Status:** External research, **reference only** (`AGENTS.md`: ADR numbers win; on conflict, ask). Produced by an external deep-research engine from the prompt in [`../design/2026-11-29-baby-sensing-horizon.md`](../design/2026-11-29-baby-sensing-horizon.md) Appendix A. Full report: [`2026-11-29-infant-sensor-feasibility.pdf`](2026-11-29-infant-sensor-feasibility.pdf).
> **Trust note:** the claims have not been checked independently. Several sources are 2026 preprints, vendor pages or secondary blogs. Check every regulatory date, guideline number and study figure against the primary source before it goes into an ADR, product copy or a `Nauka` card.

## 1. Bottom line

**The original idea (Mali Ritam as the "Apple Fitness" for a baby vital-sign wearable) is not buildable in 2026–2027 without breaking our core rules.** What *is* buildable is a calm, local-first **"nursery and rhythm sense-making"** layer on Apple frameworks only.

Four structural blockers:
1. **Hardware lock-in.** No infant wearable or smart camera (Owlet, Nanit, CuboAi, Miku, Sense-U, Eufy, Snuza) offers a public API, a HealthKit export or an open Bluetooth profile. Owlet scrapers break Owlet's terms and depend on its cloud. The report says Masimo Stork has been discontinued.
2. **Regulation tightened.** The FDA's safety communication (reported as 2025-09-16) says infant vital-sign monitoring is *not* "general wellness". EU MDR Rule 11 puts vital-sign software in Class IIa/IIb, and Serbia's ALIMS rules mirror this. Just *displaying* infant HR or SpO₂ trends is high-risk.
3. **Science limits.** Cry-reason "translators" perform at chance: about 36% vs 33% chance at home (Lockhart-Bouron 2023), and published "90%+" results collapse under leakage-free testing. No validated "well rested" or "sleep debt" biomarker exists for 0–36 months. Sensors cannot detect hunger.
4. **Apple platform.** HealthKit has no child or dependent profile, so infant data would corrupt the parent's own record and risk Guideline 5.1.3(ii). Apple Watch must not be used on infants.

## 2. Signal → insight verdicts

| Insight | Evidence | Risk zone | Verdict |
|---|---|---|---|
| Sleep vs wake, duration, night wakings | Moderate–strong (with diary) | Green | **Build**: manual logs first, sensor-fused later |
| Active vs quiet sleep (REM/NREM) | Weak (consumer sensors) | Yellow | **Educational only** (Blumberg twitch science), no staging |
| "Well rested" / sleep score / sleep debt | None | Yellow | **Reframe**: multi-day totals beside published wide ranges; zero scores |
| Hunger / feeding readiness | None–weak (sensors) | Green if log-based | **Build gently**: rolling feed-interval window + "watch for early cues" |
| Pain, distress, mood, temperament | Weak / none at home | **Red** (SaMD + EU AI Act emotion recognition) | **Do not build** |
| Illness onset (fever, HR rise) | Physiology strong, sensing weak | **Red** | **Do not build** |
| Cry-type translation | None–weak | Yellow–Red | **Do not build**. Binary cry-*onset* logging is fine. |
| Nursery temp, humidity, light, noise | Moderate–strong | **Green** | **Build first** |
| Raw HR / SpO₂ / RR display | n/a | **Red** | **Do not build** |

## 3. Recommended first integration (per the report)

**A 100% local "Nursery Comfort & Sound" suite**:
- **HomeKit / Matter room sensors** (e.g. Aqara T1, about 2,999 RSD in Serbian retail; IKEA TIMMERFLOTTE; Eve Room) read via `HMHomeManager`: temperature, humidity, light. Limitation: iOS gives no guaranteed background polling, so readings are taken whenever the app is opened or something is logged.
- **RuuviTag** open-protocol BLE sensor via CoreBluetooth. Its onboard history gives a gapless overnight curve without any cloud.
- **iPhone microphone (zero hardware):** a 10-second foreground "white-noise loudness check" against the <50 dBA guidance (Hugh et al. 2014; an approximate reading, not a calibrated meter), plus an optional user-started nap **Quiet Listener** using Apple's built-in `SoundAnalysis` `baby_crying` class. Audio stays in RAM only and is discarded, and only onset timestamps are stored.
- **Phase 2:** a local BLE baby scale (Beurer BY 90 / Agu Baby Wally), *after* a physical check of its Bluetooth protocol.
- **Phase 3 (2028):** EU Data Act Art. 5 user-authorised data-sharing requests to camera or mat vendors, for retrospective **sleep-timing summaries only**, never vitals. The module would be opt-in and off by default, and would need a GDPR Art. 9 consent flow.

Everything in Phases 1–2 keeps "Data Not Collected" and zero third-party SDKs.

## 4. Six anxiety-reducing UX rules (aligns with existing bans)
1. Summarise afterwards; never stream live numbers.
2. Show wide developmental bands, not targets.
3. No scores, streaks, red badges or alarm sounds.
4. Point the parent back to the baby ("watch for rubbing eyes or mouthing").
5. Put safe-sleep reminders quietly in setup. Never imply safety or SIDS protection.
6. Design graceful off-ramps: logging less as routines mature is a good thing.

## 5. Copy formula + red lines
**Formula:** factual observation → wide peer-reviewed context → gentle, non-directive nudge back to the baby. This maps onto our Layer 1 + Layer 2 split.

**Never write** (the report's examples): "tells you when your baby needs you" (wording the FDA cited in its 2021 warning letter to Owlet); "may be developing a fever"; "82% hungry, 14% lonely"; "Sleep Score 58/100 / sleep debt"; "rest easy, breathing safely all night".

## 6. Cross-impacts on existing decisions (to check; nothing decided here)
- **`v1.2` AI companion (`ADR-028`, cloud Worker):** the report says an EU AI Act Art. 50 "you're talking to an AI" disclosure applies (reported as live since 2026-08-02), as does App Store Guideline 5.1.2(i), explicit consent before sending data to a third-party AI. It suggests evaluating on-device Apple Foundation Models. **Flag for the `v1.2` spec owner.**
- **Guideline 5.1.3(ii) / iCloud:** we already block CloudKit and KVS in `lint-copy.py`. The report also warns against syncing infant health records to CloudKit for multi-caregiver features. That's consistent with the current gate.
- **Mood or emotion labels from voice:** this would also apply to any future voice feature. Never infer the baby's emotion from audio.

## 7. Items the report itself flags as unverified
The Bluetooth protocols of the Beurer BY 90 and Agu Wally; the date the Masimo Stork app shuts down; Owlet360's EU pricing; the commercial status of the Bubbe bottle; any EU Data Act Art. 5 enforcement against baby-monitor vendors; ALIMS precedent for non-clinical infant apps (the report suggests a paid ALIMS expert opinion before any physiological feature).
