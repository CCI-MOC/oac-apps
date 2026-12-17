#!/usr/bin/env bash
set -euo pipefail

# Set up ACS (Advanced Cluster Security) on a cluster.
#
# Generates an init bundle on the hub's Central, applies the
# RHSB-2026-022 workaround for OpenShift 4.22 (strip OLMv0 role
# aggregation labels), and applies the bundle to the target cluster.
#
# For a hub, set both KUBECONFIG and HUB_KUBECONFIG to the same file.
#
# Prerequisites:
#   - HUB_KUBECONFIG set to the hub cluster's kubeconfig (where Central runs)
#   - KUBECONFIG set to the target cluster's kubeconfig
#   - The rhacs operator installed on the target cluster
#
# Usage:
#   HUB_KUBECONFIG=path/to/hub.kubeconfig \
#     KUBECONFIG=path/to/workload.kubeconfig \
#     CLUSTER_NAME=se-prod-workload0 \
#     ./bootstrap/setup-acs.sh

: "${CLUSTER_NAME:?CLUSTER_NAME is required}"
: "${HUB_KUBECONFIG:?HUB_KUBECONFIG is required (path to the hub cluster kubeconfig)}"
: "${KUBECONFIG:?KUBECONFIG is required (path to the target cluster kubeconfig)}"
: "${STACKROX_NS:=stackrox}"

hub() { oc --kubeconfig "${HUB_KUBECONFIG}" "$@"; }
target() { oc --kubeconfig "${KUBECONFIG}" "$@"; }

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------

echo "Checking prerequisites..."

for cmd in oc python3; do
  if ! command -v "${cmd}" &>/dev/null; then
    echo "ERROR: ${cmd} is not installed" >&2
    exit 1
  fi
done

if ! hub whoami &>/dev/null; then
  echo "ERROR: cannot reach hub cluster (HUB_KUBECONFIG=${HUB_KUBECONFIG})" >&2
  exit 1
fi
echo "Hub:      $(hub whoami) @ $(hub whoami --show-server)"

if ! target whoami &>/dev/null; then
  echo "ERROR: cannot reach target cluster (KUBECONFIG=${KUBECONFIG})" >&2
  exit 1
fi
echo "Target:   $(target whoami) @ $(target whoami --show-server)"

if ! hub -n "${STACKROX_NS}" get deploy/central &>/dev/null; then
  echo "ERROR: Central deployment not found in ${STACKROX_NS} on the hub" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Step 1: RHSB-2026-022 workaround — strip OLMv0 role aggregation
# ---------------------------------------------------------------------------

echo ""
echo "=== Step 1: RHSB-2026-022 workaround ==="

if target get clusterrole centrals.platform.stackrox.io-v1alpha1-edit &>/dev/null; then
  echo "Stripping aggregation labels from ACS ClusterRoles..."
  for r in centrals securedclusters; do
    target label clusterrole "${r}.platform.stackrox.io-v1alpha1-edit" \
      rbac.authorization.k8s.io/aggregate-to-edit- 2>/dev/null || true
    target label clusterrole "${r}.platform.stackrox.io-v1alpha1-admin" \
      rbac.authorization.k8s.io/aggregate-to-admin- 2>/dev/null || true
  done

  echo "Verifying edit/admin cannot create securedclusters..."
  safe=true
  for r in edit admin; do
    can_create=$(target get clusterrole "${r}" -o json | python3 -c '
import sys, json
d = json.load(sys.stdin)
print(any(
    "securedclusters" in (x.get("resources") or [])
    and "create" in (x.get("verbs") or [])
    for x in d["rules"]
))')
    echo "  ${r}: securedclusters create = ${can_create}"
    if [[ "${can_create}" == "True" ]]; then
      safe=false
    fi
  done

  if [[ "${safe}" == "false" ]]; then
    echo "ERROR: aggregation labels could not be removed; edit/admin can still create securedclusters" >&2
    exit 1
  fi
else
  echo "ERROR: ACS ClusterRoles not found — the rhacs operator must be installed before running this script." >&2
  echo "Wait for the operator CSV to succeed:"
  echo "  oc --kubeconfig ${KUBECONFIG} get csv -n rhacs-operator | grep rhacs"
  exit 1
fi

# ---------------------------------------------------------------------------
# Step 2: Delete tainted SecuredCluster if present
# ---------------------------------------------------------------------------

echo ""
echo "=== Step 2: Clear tainted SecuredCluster ==="

if target -n "${STACKROX_NS}" get securedcluster stackrox-secured-cluster-services &>/dev/null; then
  tainted=$(target -n "${STACKROX_NS}" get securedcluster stackrox-secured-cluster-services \
    -o jsonpath='{.status.conditions[?(@.type=="Irreconcilable")].status}' 2>/dev/null || echo "")
  if [[ "${tainted}" == "True" ]]; then
    echo "SecuredCluster is tainted — deleting so ArgoCD recreates it."
    target -n "${STACKROX_NS}" delete securedcluster stackrox-secured-cluster-services
    echo "Waiting for ArgoCD to recreate it..."
    for i in $(seq 1 30); do
      if target -n "${STACKROX_NS}" get securedcluster stackrox-secured-cluster-services &>/dev/null; then
        echo "SecuredCluster recreated."
        break
      fi
      sleep 10
    done
  else
    echo "SecuredCluster exists and is not tainted, continuing."
  fi
else
  echo "No SecuredCluster yet — ArgoCD will create it after the init bundle is applied."
fi

# ---------------------------------------------------------------------------
# Step 3: Generate and apply init bundle
# ---------------------------------------------------------------------------

echo ""
echo "=== Step 3: Generate and apply init bundle ==="

if target -n "${STACKROX_NS}" get secret collector-tls &>/dev/null; then
  echo "Init bundle secrets already exist in ${STACKROX_NS}. Skipping."
  echo "To regenerate, delete the init bundle secrets first:"
  echo "  oc --kubeconfig ${KUBECONFIG} -n ${STACKROX_NS} delete secret admission-control-tls collector-tls sensor-tls"
else
  umask 077
  BUNDLE=$(mktemp)
  trap 'rm -f "${BUNDLE}"' EXIT

  echo "Generating init bundle for ${CLUSTER_NAME} from hub Central..."
  CENTRAL_PASSWORD="$(hub -n "${STACKROX_NS}" get secret central-htpasswd \
    -o go-template='{{index .data "password" | base64decode}}')"

  hub -n "${STACKROX_NS}" exec deploy/central -- \
    roxctl central init-bundles generate "${CLUSTER_NAME}" \
      --insecure-skip-tls-verify \
      --password "${CENTRAL_PASSWORD}" \
      --output-secrets - > "${BUNDLE}"

  echo "Applying init bundle to target cluster..."
  target -n "${STACKROX_NS}" apply -f "${BUNDLE}"
  rm -f "${BUNDLE}"
  trap - EXIT
  echo "Init bundle applied."
fi

# ---------------------------------------------------------------------------
# Step 4: Wait for SecuredCluster
# ---------------------------------------------------------------------------

echo ""
echo "=== Step 4: Wait for SecuredCluster ==="

echo "Waiting for SecuredCluster to become Available (up to 5 minutes)..."
for i in $(seq 1 30); do
  available=$(target -n "${STACKROX_NS}" get securedcluster stackrox-secured-cluster-services \
    -o jsonpath='{.status.conditions[?(@.type=="Available")].status}' 2>/dev/null || echo "")
  if [[ "${available}" == "True" ]]; then
    echo "SecuredCluster is Available."
    break
  fi

  tainted=$(target -n "${STACKROX_NS}" get securedcluster stackrox-secured-cluster-services \
    -o jsonpath='{.status.conditions[?(@.type=="Irreconcilable")].status}' 2>/dev/null || echo "")
  if [[ "${tainted}" == "True" ]]; then
    echo "ERROR: SecuredCluster is tainted — OLM re-added the aggregation labels before ArgoCD recreated it." >&2
    echo "This script is idempotent; re-run it to strip the labels and try again."
    exit 1
  fi

  if [[ $i -eq 30 ]]; then
    echo "WARNING: SecuredCluster not Available after 5 minutes."
    echo "Check status with:"
    echo "  oc --kubeconfig ${KUBECONFIG} -n ${STACKROX_NS} get securedcluster -o yaml"
    echo ""
    echo "To nudge reconciliation:"
    echo "  oc --kubeconfig ${KUBECONFIG} -n ${STACKROX_NS} annotate securedcluster stackrox-secured-cluster-services reconcile-nudge=\$(date +%s) --overwrite"
    exit 1
  fi
  sleep 10
done

echo ""
echo "=== Done ==="
