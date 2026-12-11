# Circles — Agent guidance

Circles is a **Rails 8.1 Hotwire** single-user operator app with **three separate
data tracks** (Option B: no shared Contact). Implement **one phase at a time**.
Do not start the next phase until the previous phase’s done-when smoke passes
and go-ahead is given.

## Verification / merge

- **PR review:** Free CI Review gates (≤150 LOC + `scripts/circles_invariant_scan.py`) + Composer five-check via `.cursor/rules/code-review.mdc` (see `.cursor/RULES_USAGE.md`). No paid LLM APIs. Merge when CI is green and sticky `<!-- circles-shrek-review -->` says `Verdict: APPROVED`. Do not send PRs to Brian.

## Tracks

| Track | Purpose | Nature |
|-------|---------|--------|
| **Conference** | Relationship building from events/meetups | Non-transactional |
| **Employment** | SWE/FDE job search (Scout-shaped) | Transactional apply pipeline |
| **Client leads** | Freelance/consulting prospecting | Lead generation |

Graphs are fully separate: **no foreign keys between tracks**. Duplicates of the
same human across tracks are allowed. Do **not** invent a shared `Contact` /
`Person` to DRY Conference and Clients.

## Locked platform

- PostgreSQL 16 + Solid Queue (`SOLID_QUEUE_IN_PUMA` ok for v1)
- Devise single-user (registration/password routes disabled)
- Hosting: **on-demand Docker Compose** on Haswell or AM5 (`bin/circles-up` /
  `bin/circles-down`). Not Watchtower k3s, Fly, Vercel, or Kamal.
- FRIDAY (right-side chat panel) is **P5 only**, and local LLM inference is
  **AM5 + RTX 3060 only**. Haswell may run UI/DB without FRIDAY.
- **No migration** from Saber/Scout. Scout is a pattern source for Employment
  only. Saber was a POC with no data to migrate.

## Invariants (never violate)

- No LinkedIn scrape
- No ATS auto-apply
- No auto-DM
- FRIDAY never owns triage, cadence math, or send
- Default `bin/circles-down` **keeps** the `circles_pg` named volume

## Phases

| Phase | Done when |
|-------|-----------|
| **P0** | `bin/circles-up` → Devise login → `GET /up` 200 → `bin/circles-down` (volume kept) |
| **P1** | Left nav + three stub dashboards + empty track schemas (zero cross-FKs) |
| **P2** | Employment MVP (discover / triage / pipeline) |
| **P3** | Conference MVP (connections, touches, cadence) |
| **P4** | Client leads MVP (pipeline + draft/approve) |
| **P5** | FRIDAY right chat + namespaced tools on AM5+RTX 3060 |

## Design habits

- Skinny models; service objects as the public write API
- Namespaces: `Conference::`, `Employment::`, `Clients::`, `Friday::`
- Duplication over wrong abstraction across tracks
