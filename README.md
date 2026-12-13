# Circles

Three-track operator app for **Conference** (relationship building),
**Employment** (job search), and **Client leads** (freelance prospecting).

Greenfield Rails 8.1 Hotwire app. **Option B:** three separate graphs, no shared
Contact. No data migration from Saber or Scout (Scout is Employment patterns
only).

## Run on workstation (Haswell or AM5)

On-demand Docker Compose. Spin up when working; tear down when done. Named
Postgres volume `circles_pg` survives `down` unless you pass `-v`.

```bash
bin/circles-up          # builds, starts web + db on 127.0.0.1:3000
# open http://127.0.0.1:3000 — auto-signed as seed owner (no login form)
bin/circles-down        # stops containers; keeps circles_pg
# bin/circles-down -v  # destructive wipe — only when intentional
```

Health check: `GET /up` → 200.

Copy `.env.example` → `.env` is automatic on first `circles-up` if `.env` is
missing (generates `SECRET_KEY_BASE`).

## Stack

- Rails 8.1 + Hotwire (Turbo/Stimulus) + Tailwind
- PostgreSQL 16
- Solid Queue in Puma (`SOLID_QUEUE_IN_PUMA=true`)
- Devise single-user (no registration UI)

## Lab deploy (AM5 k3s)

Option B manifests (full web + MCP, in-cluster Postgres PVC, ClusterIP +
Tailscale Operator annotations, ACL paste-only): see `deploy/k8s/README.md`.
Grokbot connect dry-run: `deploy/k8s/CONNECT.md`.

## Phases

Ship **one phase at a time**. Current target after this foundation: P1 shell +
schemas. See `AGENTS.md` and the Circles three-track plan.

| Phase | Outcome |
|-------|---------|
| P0 | Compose up → login → `/up` → down (volume kept) |
| P1 | Left nav + stub track dashboards + empty schemas |
| P2–P4 | Employment → Conference → Clients MVPs |
| P5 | FRIDAY right chat (AM5 + RTX 3060 only) |

## Invariants

No LinkedIn scrape, no ATS auto-apply, no auto-DM. FRIDAY never owns triage,
cadence math, or send.

## PR review (Shrek / Composer)

Free CI **Review** workflow (≤150 LOC + invariant scan + sticky `Verdict: APPROVED|FLAGGED`); Composer five-check (`.cursor/rules/code-review.mdc`) on top. No paid LLM APIs. Details: [`.cursor/RULES_USAGE.md`](.cursor/RULES_USAGE.md).

## MCP (Streamable HTTP)

Authenticated MCP endpoint for remote assistants on the private Tailscale
tailnet (`tag:grokbot`). Mounted at `/mcp`. **Not** routed through FRIDAY.

### Auth

Every request — including `GET /mcp/health` — requires:

```http
Authorization: Bearer <MCP_BEARER_TOKEN>
```

Missing or wrong token → `401`. Set `MCP_BEARER_TOKEN` in the environment
(k8s Secret in lab). Never log or return the raw token.

Health (Bearer required):

```bash
curl -fsS -H "Authorization: Bearer $MCP_BEARER_TOKEN" \
  http://127.0.0.1:3000/mcp/health
# → {"ok":true}
```

### MCP Inspector (local)

1. `bin/circles-up` (or `bin/rails s` with Postgres + `MCP_BEARER_TOKEN` set).
2. Open MCP Inspector and connect to Streamable HTTP URL:
   - Local: `http://127.0.0.1:3000/mcp`
   - Lab (after Tailscale Operator): `https://circles-mcp.<tailnet>.ts.net/mcp`
3. Add header `Authorization: Bearer <token>` (same value as `MCP_BEARER_TOKEN`).
4. Expect `initialize` / `tools/list` to succeed. **Catalog size:** `tools/list`
   returns **39** `employment.*` tools (primaries + deprecated aliases). Verified
   against the MCP registry on `main`.

### Employment tool matrix

Each group owns its own tables. Prefer **primary** names; deprecated aliases stay
registered until a later cut.

| Group | Tables | Primary tools | Deprecated aliases |
|-------|--------|---------------|--------------------|
| **Apply log** | `Employment::Application` | `apply_log_list` / `get` / `summary` / `create` / `update_status` / `create_batch` / `update_status_batch` | — |
| **Leads / outreach** | `OutreachContact` / `OutreachOpportunity` (lead) / `Reminder` / `Touch` | `outreach_contacts_list` / `outreach_contact_get` / `create` / `update`; `lead_list` / `lead_get` / `lead_create` / `lead_set_stage`; `outreach_touch_log`; `outreach_reminders_due` / `reminder_create` / `snooze` / `complete` | `outreach_opportunities_list` → `lead_list`; `outreach_opportunity_get` → `lead_get`; `outreach_opportunity_create` → `lead_create`; `outreach_opportunity_set_stage` → `lead_set_stage` |
| **Commitments** | `Employment::Commitment` (+ nudge via `reminders.source_commitment_id`) | `commitment_create` / `commitment_complete` / `commitment_get` / `commitments_list` / `commitments_overdue` | — |
| **Board jobs** | `Employment::Job` (discover/triage; not apply log, not CRM) | `board_jobs_list` / `board_jobs_get` / `board_jobs_update_status` | `pipeline_list` / `pipeline_get` / `pipeline_update_status` |
| **Interview process** | `InterviewProcess` / `InterviewStage` (XOR origin: lead **or** application) | `interview_process_create_from_lead` / `create_from_application` / `get` / `list`; `interview_stage_update` | — |

All names above are under the `employment.` prefix.

**Shipped:** application `jd_url` is NOT NULL with a full unique index. Live inventory was
null=0 / blank=0 / dupes=0 before deploy; do not run this migration against a dirty DB.

### Manual QA notes

**Lead → interview** (`employment.interview_process_create_from_lead`):

1. Create/open a lead (`lead_create` / `lead_list`); optionally add a pending reminder.
2. Call `interview_process_create_from_lead` with the lead id.
3. Expect: process + copied default stages; lead `stage=converted` (CLOSED); pending/snoozed reminders canceled; second convert call fails (already converted / process exists).

**Application → interview** (`employment.interview_process_create_from_application`):

1. Create/open an apply-log row (`apply_log_create` / `list`); set `next_action*` if useful.
2. Call `interview_process_create_from_application` with the application id.
3. Expect: process + stages; application `status=interview`; `next_action` / `next_action_at` cleared; `board_job_id` copied from `application.job_id` when present; second convert fails.

**Overdue nudge idempotency** (`employment.commitments_overdue`):

1. Create a **contact**-owned open commitment with `due_at` in the past.
2. Call `commitments_overdue` twice (optional `owner=contact`).
3. Expect: one open nudge reminder on the lead (`source_commitment_id` set); second call does not create another. Self-owned overdue rows list only — no nudge.

### Safety

- Read tools preferred; write tools are narrow, never delete, never send email,
  never ATS-submit.
- Rate-limited via Rack::Attack on `/mcp` (per IP + token fingerprint).
- No Funnel / public Ingress — Tailscale only in lab.
