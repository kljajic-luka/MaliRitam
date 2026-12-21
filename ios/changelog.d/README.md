# Changelog entries, one file per PR

A PR never edits `ios/CHANGELOG.md`. If it changes something a parent can see, or release readiness, it adds **one new file** here, so two open PRs can never conflict.

- **Name:** the branch without its prefix, lower case with dashes: `feat/bedside-moment-pill` becomes `bedside-moment-pill.md`. The path rules in `.github/risk-tiers.yml` read file names, so words like `backup` or `sync` raise the PR's tier.
- **Content:** one or more of `### Added`, `### Changed`, `### Deprecated`, `### Removed`, `### Fixed`, `### Security`, each with one-line entries for a reader who has not seen the PR.

```markdown
### Changed
- Night Home keeps the last feed in view while a sleep runs.
```

Internal-only work (tests, CI, rules, refactors) adds no file. See what the next release will say with `python3 scripts/changelog.py preview`. `./scripts/release.sh --cut-changelog vX.Y.Z` folds every file into `ios/CHANGELOG.md` and deletes them. `scripts/check-docs-drift.py` checks the format.
