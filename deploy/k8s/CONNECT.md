# Circles MCP — grokbot connect checklist

Dry-run for SP-123 / parent SP-121. Target: **AM5 Fedora k3s**, MagicDNS
`circles-mcp`. No Funnel. ACL paste-only: [`ACL.paste.jsonc`](./ACL.paste.jsonc)
(review in Tailscale admin; do not apply from agents).

Replace `<tailnet>` with your tailnet DNS suffix (e.g. `tail12345.ts.net` →
`circles-mcp.tail12345.ts.net`).

Project-store copy (durable): Spec Project
`docs/circles-mcp-connect-checklist.md`.

## Redeploy after `main` merges (required)

**There is no GitHub Actions deploy.** CI/Review only gate PRs. Live MCP stays
on the last image rolled onto the node until an operator rebuilds and
`kubectl set image`s. Merging apply-log / MCP PRs alone does **not** update
`https://circles-mcp.<tailnet>.ts.net/mcp`.

Operator roll (on the k3s node, or any host with `kubectl` + registry push):

1. Sync clean `origin/main` into the lab source tree (rsync or fresh clone).
2. Build + push `<registry>/circles:<tag>` from repo-root `Dockerfile` (also
   retag `:lab` if that is the lab convention).
3. If `db/migrate` changed since the last roll (e.g. apply-log list/exact-filter
   indexes): delete Job `circles-migrate`, apply
   `deploy/k8s/migrate-job.yaml` with the new image, wait
   `--for=condition=complete`.
4. `kubectl -n circles set image deploy/circles web=<registry>/circles:<tag>`
   then `rollout status deploy/circles`.
5. Or run [`scripts/circles_k8s_roll.sh`](../../scripts/circles_k8s_roll.sh)
   with `CIRCLES_SRC` + `CIRCLES_IMAGE` set (see script header).

Do **not** put private registry hostnames, node names, LAN IPs, or tailnet
FQDNs into public PR bodies. Keep those in the operator shell only.

## HTTPS-only clients

Use `https://` MCP URLs only. Tailscale HTTP→HTTPS 301 can drop POST bodies, so
`http://…/mcp` `tools/call` fails. No Rails/ingress HTTP accept change.

## Final MCP URL pattern

| Surface | URL |
|---------|-----|
| MCP Streamable HTTP | `https://circles-mcp.<tailnet>.ts.net/mcp` |
| Health (Bearer required) | `https://circles-mcp.<tailnet>.ts.net/mcp/health` |
| In-cluster rails health | `http://circles.circles.svc:80/up` (ClusterIP; not Tailscale) |

## Authorization header

Every MCP request **and** `GET /mcp/health`:

```http
Authorization: Bearer <MCP_BEARER_TOKEN>
```

Token lives in Secret `circles-mcp` → `MCP_BEARER_TOKEN`. Missing/wrong → `401`.
Never put the token in URLs, tool results, or logs.

```bash
export MCP_BEARER_TOKEN='…'   # from Secret
export MCP_BASE="https://circles-mcp.<tailnet>.ts.net"

curl -sS -o /dev/null -w "%{http_code}\n" "$MCP_BASE/mcp/health"   # → 401
curl -fsS -H "Authorization: Bearer $MCP_BEARER_TOKEN" "$MCP_BASE/mcp/health"
# → {"ok":true}
```

## Rotate `MCP_BEARER_TOKEN`

1. Generate a new secret: `openssl rand -hex 32`
2. Update Secret `circles-mcp` key `MCP_BEARER_TOKEN` (keep other keys intact)
3. `kubectl -n circles rollout restart deploy/circles && kubectl -n circles rollout status deploy/circles`
4. Point grokbot / MCP Inspector at the **new** token
5. Old token → `401`; new token → health `200` `{"ok":true}`
6. Scrub old token from shells, docs, and chat

## Checklist

### 1. Cluster workloads (AM5)

- [ ] `kubectl -n circles get ns,secret,sts,svc,deploy,job`
- [ ] Secret `circles-mcp` filled (not `secret.example.yaml`)
- [ ] Postgres StatefulSet Ready; PVC bound
- [ ] Job `circles-migrate` Complete
- [ ] Deployment `circles` 1/1 Ready
- [ ] Service `circles` type **ClusterIP** (no LoadBalancer / NodePort / public Ingress)
- [ ] Ingress `circles` with `ingressClassName: tailscale`, TLS host `circles-mcp`

### 2. Tailscale Operator

- [ ] Operator running on AM5 k3s
- [ ] Tailnet **HTTPS Certificates** + MagicDNS enabled (admin DNS page)
- [ ] Ingress tags `tag:k8s,tag:mcp`; ADDRESS shows `circles-mcp.<tailnet>.ts.net`
- [ ] Device `circles-mcp` online in admin console
- [ ] **No Funnel**

### 3. ACL (paste + Brian verify)

- [ ] Paste `ACL.paste.jsonc`; save after review
- [ ] Tests: `tag:grokbot` → `tag:mcp:443` only; deny SSH / `tag:mcp:22`
- [ ] Operator tag owns `tag:mcp`

### 4. Health from grokbot host

- [ ] No Bearer → `401`
- [ ] Good Bearer → `200` `{"ok":true}` (no token in body)

### 5. MCP Inspector

- [ ] URL `https://circles-mcp.<tailnet>.ts.net/mcp` + Bearer header
- [ ] Employment read + write tools listed; no Conference/Clients

### 6. Functional smoke

- [ ] `tools/list` includes `employment.apply_log_summary`
- [ ] `employment.apply_log_list` `{limit:1}` rows include `jd_url`, `source`,
      `resume_variant` (resume catalog key)
- [ ] Exact filters each return OK (empty list fine): `source`, `ats_provider`,
      `resume_variant`, `jd_url` (plus date filters `applied_after`/`before`,
      `created_after`/`before`)
- [ ] `employment.apply_log_summary` OK (e.g. `created_after`/`before` today)
- [ ] Unknown list arg (e.g. `source` typo key or `page`) → tool `isError`
      validation text, **not** JSON-RPC `-32603` Internal error
- [ ] One write on throwaway row; UI reflects it
- [ ] No `delete_*` tools

### 7. Negatives

- [ ] Untagged host: Tailscale deny on :443
- [ ] Bad Bearer → `401`

### 8. Mark connected

- [ ] SP-123 / parent SP-121 → **connected**

## Tool catalog (v1 Employment — 3 groups)

| Group | Tables | Read tools | Write tools |
|-------|--------|------------|-------------|
| **Apply log** | `Employment::Application` | `apply_log_list`/`get`/`summary` | `apply_log_create`, `apply_log_create_batch`, `apply_log_update_status` |
| **Outreach / leads** | `OutreachContact / Opportunity / Reminder / Touch` | `outreach_contacts_list`/`get`, `lead_list`/`get` (`outreach_opportunities_*` deprecated), `outreach_reminders_due` | `outreach_contact_create`/`update`, `lead_create`/`lead_set_stage` (`outreach_opportunity_*` deprecated), `outreach_touch_log`, `outreach_reminder_create`/`snooze`/`complete` |
| **Board jobs** | `Employment::Job` | `board_jobs_list`/`get` (`pipeline_*` deprecated) | `board_jobs_update_status` (`pipeline_update_status` deprecated) |

**Read:** `apply_log_list/get/summary`, `outreach_contacts_list/get`,
`lead_list/get`, `outreach_reminders_due`,
`board_jobs_list/get`

**Write (never delete):** `apply_log_create`, `apply_log_update_status`,
`outreach_contact_create`, `lead_create`,
`lead_set_stage`, `outreach_touch_log`,
`outreach_reminder_create`, `outreach_reminder_snooze`,
`outreach_reminder_complete`, `board_jobs_update_status`
