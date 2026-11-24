---
name: founder-explain
description: Translate a PR, commit, or diff into a jargon-light 2-minute Product Owner review brief (3 bullets, LOW/MEDIUM/HIGH risk, verified vs BLOCKED table, 2-minute check, and open founder decisions).
---
# Founder Explain Skill (`/founder-explain`)

Use this skill whenever summarizing a completed PR or milestone for the solo non-coder Product Owner. Always match the Product Owner's language (English or Serbian `sr-Latn`, Ekavica).

## Required 2-Minute Brief Structure

1. **What Changed (3 bullets max):**
   - Plain everyday language focused on what a tired parent/caregiver experiences at 3 a.m., or what business/compliance risk was closed. Avoid Swift/Xcode jargon unless translated in parentheses.
2. **Risk Level:** `LOW` / `MEDIUM` / `HIGH` — with 1 sentence explaining the worst-case failure mode if a bug slipped through (e.g., data loss, privacy leak, App Review rejection, or purely visual/tooling).
3. **What Was Verified vs. Not Verified:**
   - Compact list/table separating automated `PASS` checks (local + GitHub Actions CI run IDs) from anything **`BLOCKED (needs Mac/device)`** or **`MANUAL-HUMAN-REQUIRED`**. Never blur simulator/Linux checks with real-iPhone verification.
4. **Your 2-Minute Check:**
   - 2–3 concrete things the Product Owner can verify themselves (files to skim, screenshots/CI summary to glance at, or what to try on iPhone next).
5. **Decision Needed From You (if any):**
   - Explicit question(s) via `ask_question` with at least one `(Recommended)` option. If a PR cannot be understood in 2 minutes from this brief, clarify before asking to merge.
