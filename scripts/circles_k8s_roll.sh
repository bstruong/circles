#!/usr/bin/env bash
# Roll Circles web+MCP on the lab k3s cluster after origin/main merges.
# There is no GitHub Actions deploy — this (or the equivalent kubectl steps)
# is required for https://circles-mcp.<tailnet>.ts.net/mcp to pick up code.
#
# Run on the k3s node (or any host with kubectl + registry push access).
# Never print Secret values; never commit real registry/host FQDNs in PRs.
#
# Required:
#   CIRCLES_SRC    Absolute path to a clean Circles tree at the commit to ship
#   CIRCLES_IMAGE  Full image ref including tag (e.g. registry.example/circles:lab-YYYYMMDD)
#
# Optional:
#   CONTAINER_ENGINE  podman (default) or docker
#   REGISTRY_AUTHFILE Auth file for push (podman --authfile / docker config)
#   SKIP_BUILD=1      Image already built and pushed
#   SKIP_MIGRATE=1    No new db/migrate since last roll
#   SKIP_PUSH=1       Build local-only (node can pull via local tag / load)
set -euo pipefail

die() { echo "circles_k8s_roll: $*" >&2; exit 1; }

: "${CIRCLES_SRC:?Set CIRCLES_SRC to the Circles source tree}"
: "${CIRCLES_IMAGE:?Set CIRCLES_IMAGE to registry/repo:tag}"

ENGINE="${CONTAINER_ENGINE:-podman}"
command -v kubectl >/dev/null || die "kubectl not found"
command -v "$ENGINE" >/dev/null || die "$ENGINE not found"
[[ -d "$CIRCLES_SRC" ]] || die "CIRCLES_SRC is not a directory: $CIRCLES_SRC"
[[ -f "$CIRCLES_SRC/Dockerfile" ]] || die "No Dockerfile under CIRCLES_SRC"
[[ -f "$CIRCLES_SRC/deploy/k8s/migrate-job.yaml" ]] || die "Missing deploy/k8s/migrate-job.yaml"

cd "$CIRCLES_SRC"

if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  echo "==> Building $CIRCLES_IMAGE"
  "$ENGINE" build -t "$CIRCLES_IMAGE" .
  if [[ "${SKIP_PUSH:-0}" != "1" ]]; then
    echo "==> Pushing $CIRCLES_IMAGE"
    if [[ -n "${REGISTRY_AUTHFILE:-}" ]]; then
      "$ENGINE" push --authfile "$REGISTRY_AUTHFILE" "$CIRCLES_IMAGE"
    else
      "$ENGINE" push "$CIRCLES_IMAGE"
    fi
  fi
fi

if [[ "${SKIP_MIGRATE:-0}" != "1" ]]; then
  echo "==> Migrate Job with $CIRCLES_IMAGE"
  kubectl -n circles delete job circles-migrate --ignore-not-found
  sed "s|circles:local|${CIRCLES_IMAGE}|g" deploy/k8s/migrate-job.yaml | kubectl apply -f -
  kubectl -n circles wait --for=condition=complete job/circles-migrate --timeout=180s
fi

echo "==> Roll deploy/circles → $CIRCLES_IMAGE"
kubectl -n circles set image deploy/circles "web=${CIRCLES_IMAGE}"
kubectl -n circles rollout status deploy/circles --timeout=180s

echo "==> Done. Smoke with deploy/k8s/CONNECT.md §6 (Bearer from Secret circles-mcp)."
echo "    Confirm apply_log_summary, list row keys, filters, unknown-arg validation."
