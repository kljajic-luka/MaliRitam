---
name: kickoff-spec
description: Generate a standardized Session-1 to Session-2 Kickoff Spec Contract (YAML header, blast-radius fence, EARS requirements mapped 1:1 to tests, invariants, decision gate, and boundary test matrix) for any Mali Ritam PR.
---
# Kickoff Spec Skill (`/kickoff-spec`)

Use this skill at the end of a planning or closeout turn to produce a compact, deterministic **Session-1 -> Session-2 Kickoff Prompt** for a fresh single-goal chat (lane `ui`, `core` or `ops`).

## Mandatory Contract Structure

Every Kickoff Spec MUST include all 7 sections below in order:

```markdown
Lane <ui|core|ops> — Single Goal (<Concise Mission Title>)

---
spec_id: <DOMAIN-WAVE-NNN>
lane: <ui|core|ops>
branch: <feat|fix|chore|polish>/<short-slug>
base: main
max_net_loc: <integer, default <= 450>
---

## 1. Goal & Outcome
One crisp paragraph naming the user/caregiver or engineering outcome and why it matters at 3 a.m.

## 2. Blast-Radius Fence
- ALLOWED_PATHS: exact file/directory globs this PR may touch.
- FORBIDDEN_PATHS: explicit off-limits paths (always include `legacy-web/**` and secret/signing files; include `ios/**/*.swift` for non-iOS governance PRs).
- NON_GOALS: concrete scope exclusions so the next agent does not drift.

## 3. Verifiable Requirements (EARS — Mapped 1:1 to Checks/Tests)
- REQ-1 (<Short Name>): WHEN <trigger>, THE SYSTEM SHALL <observable behavior>.
  -> Verify: <exact command or unit test proving both positive & negative cases>.
- REQ-2 ...

## 4. Invariants Under Threat
- List the Mali Ritam invariants touched by this PR (Zero-SDK, Class A SQLite, `Dnevna nega` isolation, bilingual `sr-Latn`/`en` non-clinical copy, local-Mac vs. Linux/cloud verification split, existing test counts).

## 5. Mandatory Founder Decision Gate
- Instruct the agent to read `docs/HANDOFF.md`, `gh pr list --state open` and `ALLOWED_PATHS`, run `python3 scripts/ci/lane_overlap.py claims <Swift files>`, propose a tight 10–15 line plan, surface real trade-offs with 2–3 options (first option `(Recommended)`), and STOP for approval before editing.

## 6. Spec-First Boundary Test Matrix
| Case | Input / State | Expected Outcome | Test / Sensor |
|---|---|---|---|
| Happy path | ... | ... | ... |
| Boundary / edge | ... | ... | ... |
| Failure / bypass | ... | ... | ... |

## 7. Verification & Closeout
- Run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`.
- Run a fresh read-only `/independent-review` subagent on the full diff.
- Open the PR with its `## Handoff` section, the label `lane:<ui|core|ops>` and the commit trailer `Lane: <ui|core|ops>`, run `gh pr merge --auto --squash` (the `Risk tier` check decides whether the Founder's yes is needed), then print `✅ MISSION COMPLETE — CLOSE THIS CHAT` + next Kickoff Prompt.
```

## Guardrails
- Keep every Kickoff Spec focused on **one atomic PR** (`<= 450` net Swift LOC when touching `ios/`).
- Never ask the Product Owner for local Mac/Xcode commands or repeat decided rows in `docs/FOUNDER_DECISIONS.md`.
- Never include real parent emails, baby names, or decrypted backups in any Kickoff Spec.
