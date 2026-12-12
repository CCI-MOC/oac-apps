#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! oc whoami &>/dev/null; then
  echo "ERROR: not logged in to an OpenShift cluster (oc whoami failed)" >&2
  exit 1
fi
echo "Logged in as $(oc whoami) to $(oc whoami --show-server)"
MC="$SCRIPT_DIR/machineconfigs"

echo "=== Verify FIPS ==="
oc get nodes
for n in $(oc get nodes -o name); do
  echo -n "$n: "
  oc debug $n -q -- chroot /host cat /proc/sys/crypto/fips_enabled
done

echo "=== Verify LUKS+Tang ==="
for n in $(oc get nodes -o name); do
  oc debug $n -q -- chroot /host sh -c 'for m in root etcd lvms; do
    [ -e /dev/mapper/$m ] || continue
    d=$(cryptsetup status $m | awk "/device:/{print \$2}")
    echo "$(hostname) $m keyslots=$(cryptsetup luksDump $d | grep -cE "^  [0-9]+: luks2") $(clevis luks list -d $d)"
  done'
done

echo "=== Enable etcd encryption ==="
oc patch apiserver cluster --type merge -p '{"spec":{"encryption":{"type":"aesgcm"}}}'
echo "Waiting for etcd encryption (~20 min)..."
oc wait kubeapiserver cluster --for=condition=Encrypted --timeout=30m
oc wait openshiftapiserver cluster --for=condition=Encrypted --timeout=30m

echo "=== USBGuard on masters ==="
oc patch mcp master --type merge -p '{"spec":{"paused":true}}'
oc apply -f "$MC/usbguard-enable-machineconfig.yaml"
oc patch mcp master --type merge -p '{"spec":{"paused":false}}'
echo "Waiting for master MCP rollout..."
oc wait mcp/master --for=condition=Updated --timeout=90m

echo "=== USBGuard on workers ==="
oc apply -f "$MC/usbguard-enable-worker-machineconfig.yaml"
echo "Waiting for worker MCP rollout..."
oc wait mcp/worker --for=condition=Updated --timeout=90m

echo "=== Done ==="
