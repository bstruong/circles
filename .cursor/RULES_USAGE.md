# Circles code review usage

High-signal review before merge. **Free tooling only** (no paid LLM APIs/keys/hosted AI). CI runs mechanical gates; Composer applies the five-check rule on top.

## CI gates (required)

Non-draft PRs run **Review** (`.github/workflows/review.yml`):

1. **Size gate (hard):** `DIFF_BASE=origin/<base> ./scripts/check-diff-size.sh` — fail if churn **> 150**. Override with label `large-change-approved`.
2. **Invariant scan:** `scripts/circles_invariant_scan.py` (no network/LLM) — strong-params mass-assign, auth skip, SQL `#{}`, unsafe migrations, blind `retry_on`.
3. **Sticky:** one comment `<!-- circles-shrek-review -->` with `Verdict: APPROVED|FLAGGED` (GITHUB_TOKEN only).

## Composer / Cursor layer (required for merge judgment)

CI APPROVED ≠ full Shrek approval. Attach `@git` (`main..HEAD`), `@code-review.mdc`, and one-sentence PR intent.

| Sticky line | Meaning |
|---|---|
| `**Verdict: APPROVED**` | CI mechanical gates green |
| `**Verdict: FLAGGED**` | Size and/or invariant scan failed |

Merging agents: merge only when **CI is green**, sticky is **Verdict: APPROVED**, and Composer five-check has no BLOCKER/HIGH. Do not send PRs to Brian.

Example sticky body:

```markdown
<!-- circles-shrek-review -->
## Shrek Review

**Verdict: APPROVED**

- residual risk bullet
```

## Optional local LLM

Local Ollama (or similar) is optional for offline drafting only — never required, never in CI, never a paid API.

## Notes

- Rule: `.cursor/rules/code-review.mdc`
- Hard ≤150 churn (or `large-change-approved`) is required for APPROVED.
