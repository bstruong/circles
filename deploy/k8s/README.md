# Circles on AM5 k3s (Option B)

Full Circles **web + MCP** on the AM5 Fedora Watchtower **k3s** cluster.
Postgres is **in-cluster PVC**. Exposure is **ClusterIP + Tailscale Operator**
only — no Funnel, no public Ingress, no NodePort.

## Prerequisites

- Tailscale Kubernetes Operator installed on AM5 k3s
- Container image built from repo root `Dockerfile` and loadable on the node
- Filled Secret from `secret.example.yaml` (never commit real values)

## Apply order

```bash
kubectl apply -f deploy/k8s/namespace.yaml
# fill secret.example.yaml → apply as circles-mcp
kubectl apply -f deploy/k8s/postgres.yaml
# wait for circles-pg Ready
IMAGE=circles:local  # or your registry tag
sed "s|circles:local|$IMAGE|g" deploy/k8s/migrate-job.yaml | kubectl apply -f -
kubectl wait -n circles --for=condition=complete job/circles-migrate --timeout=180s
sed "s|circles:local|$IMAGE|g" deploy/k8s/deployment.yaml | kubectl apply -f -
kubectl apply -f deploy/k8s/service.yaml
kubectl apply -f deploy/k8s/ingress.yaml
```

## Health

- In-cluster probes use `GET /up` (no Bearer).
- Tailscale MCP smoke (Bearer required):

```bash
curl -fsS -H "Authorization: Bearer $MCP_BEARER_TOKEN" \
  https://circles-mcp.<tailnet>.ts.net/mcp/health
# expect {"ok":true}; omit header → 401
```

## MCP Host allow-list

Streamable HTTP validates `Host` (DNS-rebinding protection). Defaults and
`MCP_ALLOWED_HOSTS` on the Deployment include `circles-mcp` and
`circles-mcp.example.ts.net` (replace with your real MagicDNS FQDN before apply).
After changing the env, restart the Deployment so the mounted transport rebuilds:

```bash
kubectl -n circles rollout restart deploy/circles
kubectl -n circles rollout status deploy/circles
```

Smoke `tools/list` with the full MagicDNS Host (must return 18 `employment.*` tools):

```bash
export MCP_BASE="https://circles-mcp.<tailnet>.ts.net"
curl -fsS -X POST "$MCP_BASE/mcp" \
  -H "Authorization: Bearer $MCP_BEARER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"curl","version":"0"}}}'
curl -fsS -X POST "$MCP_BASE/mcp" \
  -H "Authorization: Bearer $MCP_BEARER_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
```

## ACL

Paste `ACL.paste.jsonc` into the tailnet policy editor after review.
**Do not** apply ACL changes from this repo or agents.

## Connect

After apply + Operator + ACL: follow [`CONNECT.md`](./CONNECT.md) (grokbot
dry-run → mark SP-123 connected).
