---
name: audit-module
description: Run a deterministic read-only structural audit of Swift files under ios/ (file sizes >300/400 lines, force unwraps, stdout print calls, SQLite3 imports, and os.Logger privacy redaction) before planning a modular refactor.
---

# Module Structural Audit Skill (`/audit-module`)

Run the bundled Python scanner instead of manually reading large Swift files (saves context tokens and quota):

```bash
python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py
```

Optional path filter (e.g. auditing one folder):

```bash
python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios/LittleRhythmApp/Views
```

## Follow-Up Discipline

1. Never refactor multiple large files in one pull request — propose **one feature or module per PR** using `/plan`.
2. Verify characterization tests exist before splitting any file over 400 lines.
3. Preserve all invariants from `AGENTS.md` and `ios/DECISIONS.md` (`FileProtectionType.complete`, `PRAGMA synchronous = FULL`, zero third-party SDKs, zero `SQLite3` in Home Widgets).
4. Present findings and next steps to the Product Owner in plain everyday Serbian (`sr-Latn`, Ekavica).
