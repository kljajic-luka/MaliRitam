---
trigger: always_on
description: "Always-on session PII hygiene rule forbidding parent emails, baby-name screenshots, and decrypted backups in AI sessions."
---

# Session PII Hygiene Rule (Always On)

Never paste or attach real family, parent, or tester personally identifiable information (PII) into any AI agent session, prompt, tool call, scratch file, issue, or PR thread:

1. **No Parent or Tester Emails:** Never paste real parent, caregiver, support, or TestFlight tester email addresses. Redact to synthetic placeholders (e.g., `<parent-email>`).
2. **No Baby-Name Screenshots or Real-Device Captures:** Never paste or upload screenshots containing real baby names, birth dates, or private `Nega i terapija` notes (including TestFlight feedback screenshots). Use synthetic `BetaSynthetic` / `UITestScenarioSeeder` captures only.
3. **No Decrypted Backups or Real Logs:** Never paste decrypted `.mrbak` contents, plaintext exported `.json` baby backups, real `.csv` imports, or real SQLite exports into an agent session. Reproduce bugs exclusively with synthetic fixtures or structural error codes/counts.
