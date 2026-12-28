#!/usr/bin/env bash
# Generates authentik-sealed-secret.yaml. Run once: rerunning creates new secrets.
set -euo pipefail

out=authentik-sealed-secret.yaml
[[ -e "$out" ]] && { echo "$out already exists, refusing to overwrite" >&2; exit 1; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

kubectl create secret generic authentik-secrets \
  --namespace authentik \
  --from-literal=AUTHENTIK_SECRET_KEY="$(openssl rand -base64 60 | tr -d '\n')" \
  --from-literal=AUTHENTIK_POSTGRESQL__HOST=authentik-postgresql \
  --from-literal=AUTHENTIK_POSTGRESQL__NAME=authentik \
  --from-literal=AUTHENTIK_POSTGRESQL__USER=authentik \
  --from-literal=AUTHENTIK_POSTGRESQL__PASSWORD="$(openssl rand -hex 24)" \
  --from-literal=postgres-password="$(openssl rand -hex 24)" \
  --dry-run=client -o yaml |
  kubeseal --controller-namespace sealed-secrets --format yaml "$@" > "$tmp"

cp "$tmp" "$out"
echo "Created $out"
