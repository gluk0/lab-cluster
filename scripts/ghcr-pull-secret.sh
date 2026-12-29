#!/usr/bin/env bash
# Usage: GHCR_PAT=<classic PAT with read:packages> scripts/ghcr-pull-secret.sh
# Writes SOPS-encrypted ghcr-pull-secret manifests for the gluk0 and lab-agent namespaces.
set -euo pipefail
: "${GHCR_PAT:?set GHCR_PAT}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
USER_NAME="${GHCR_USER:-gluk0}"

auth="$(printf '%s:%s' "$USER_NAME" "$GHCR_PAT" | base64 -w0)"
cfg="$(printf '{"auths":{"ghcr.io":{"username":"%s","password":"%s","auth":"%s"}}}' "$USER_NAME" "$GHCR_PAT" "$auth")"

for pair in "gluk0:apps/website" "lab-agent:apps/lab-agent"; do
  ns="${pair%%:*}"; dir="${pair#*:}"
  out="$ROOT/$dir/ghcr-pull-secret.yaml"
  cat > "$out" <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: ghcr-pull-secret
  namespace: $ns
type: kubernetes.io/dockerconfigjson
stringData:
  .dockerconfigjson: '$cfg'
YAML
  (cd "$ROOT" && sops --encrypt --in-place "$dir/ghcr-pull-secret.yaml")
  echo "wrote $out"
done
