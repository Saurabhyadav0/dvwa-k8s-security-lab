#!/usr/bin/env bash
# Bring up a local kind cluster and deploy DVWA on it.
# Safe to re-run: the cluster step is skipped if "dvwa-lab" already exists.
set -euo pipefail

CLUSTER="${CLUSTER:-dvwa-lab}"
KIND_CONFIG="cluster/kind-config.yaml"
KUBECTL=(kubectl --context "kind-${CLUSTER}")

command -v kind >/dev/null || { echo "kind not found. Install it first: brew install kind"; exit 1; }
command -v kubectl >/dev/null || { echo "kubectl not found"; exit 1; }

echo "==> 1/5 Docker check"
docker info >/dev/null 2>&1 || { echo "Docker is not running. Start Docker Desktop first."; exit 1; }

echo "==> 2/5 kind cluster '${CLUSTER}'"
if kind get clusters | grep -qx "${CLUSTER}"; then
  echo "cluster already exists, reusing it"
else
  kind create cluster --config "${KIND_CONFIG}" --wait 120s
fi

echo "==> 3/5 apply manifests (namespace, MariaDB, DVWA)"
kubectl --context "kind-${CLUSTER}" apply -k k8s/

echo "==> 4/5 wait for rollout"
"${KUBECTL[@]}" -n dvwa rollout status deploy/dvwa-db --timeout=300s
"${KUBECTL[@]}" -n dvwa rollout status deploy/dvwa --timeout=300s

echo "==> 5/5 initialize the DVWA database (same as clicking 'Create / Reset Database')"
./demo/init-db.sh

echo
echo "DVWA is up: http://127.0.0.1:30080  (login admin / password)"
"${KUBECTL[@]}" -n dvwa get pods,svc
