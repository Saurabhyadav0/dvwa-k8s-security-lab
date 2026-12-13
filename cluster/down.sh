#!/usr/bin/env bash
# Delete the lab cluster. Nothing outside kind is touched.
set -euo pipefail

CLUSTER="${CLUSTER:-dvwa-lab}"
command -v kind >/dev/null || { echo "kind not found"; exit 1; }

if kind get clusters | grep -qx "${CLUSTER}"; then
  kind delete cluster --name "${CLUSTER}"
else
  echo "cluster '${CLUSTER}' does not exist"
fi
