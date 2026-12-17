#!/usr/bin/env bash
# Check a compliance hub right after install. Read-only apart from the
# debug pod on each node; it changes nothing. Exit 1 if any check fails.
#
#   FIPS      the cluster was installed with fips: true, and every node
#             has the kernel in FIPS mode.
#   LUKS+Tang root on every node, etcd on the control plane, lvms on the
#             workers: each is a LUKS2 volume with exactly one keyslot
#             (the clevis binding, so no passphrase) bound to Tang.
#
# DEBUG_NS is where the debug pods run (default: default).
set -uo pipefail

DEBUG_NS="${DEBUG_NS:-default}"

if ! oc whoami &>/dev/null; then
  echo "ERROR: not logged in to an OpenShift cluster (oc whoami failed)" >&2
  exit 1
fi
echo "Logged in as $(oc whoami) to $(oc whoami --show-server)"

failures=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; failures=$((failures + 1)); }

echo "=== FIPS ==="
install_config=$(oc get cm cluster-config-v1 -n kube-system -o jsonpath='{.data.install-config}')
if grep -qE '^fips: *true' <<<"$install_config"; then
  pass "install-config has fips: true"
else
  fail "install-config does not have fips: true"
fi

# One debug pod per node reports everything this script needs, as lines of
# "fips <0|1>" and "luks <name> <keyslots> <tokens> <tang>" (tang is the
# number of clevis tokens naming tang), so the checks below read text.
# shellcheck disable=SC2016  # runs on the node, so it must not expand here
probe='
echo "fips $(cat /proc/sys/crypto/fips_enabled)"
for m in root etcd lvms; do
  [ -e /dev/mapper/$m ] || continue
  d=$(cryptsetup status $m | awk "/device:/{print \$2}")
  slots=$(cryptsetup luksDump "$d" | grep -cE "^  [0-9]+: luks2")
  list=$(clevis luks list -d "$d" 2>/dev/null)
  echo "luks $m $slots $(echo "$list" | grep -c .) $(echo "$list" | grep -c tang)"
done'

for n in $(oc get nodes -o name); do
  node=${n#node/}
  roles=$(oc get "$n" -o jsonpath='{.metadata.labels}' | grep -o 'node-role.kubernetes.io/[a-z-]*' | sed 's#.*/##' | tr '\n' ' ')
  want="root"
  case " $roles " in *" control-plane "*|*" master "*) want="$want etcd" ;; *) want="$want lvms" ;; esac

  if ! out=$(oc debug -n "$DEBUG_NS" "$n" -q -- chroot /host sh -c "$probe" 2>&1); then
    fail "$node: could not read the node: $(echo "$out" | tail -1)"
    continue
  fi

  if grep -qx 'fips 1' <<<"$out"; then
    pass "$node: kernel FIPS mode on"
  else
    fail "$node: kernel FIPS mode is not on"
  fi

  for m in $want; do
    line=$(echo "$out" | grep "^luks $m " || true)
    if [ -z "$line" ]; then
      fail "$node: /dev/mapper/$m is missing (expected on $roles)"
      continue
    fi
    read -r _ _ slots tokens tang <<<"$line"
    if [ "$slots" = 1 ] && [ "$tang" -ge 1 ]; then
      pass "$node: $m is LUKS2 with one keyslot, bound to Tang"
    else
      fail "$node: $m has $slots keyslot(s) and $tang Tang token(s) of $tokens; want 1 and at least 1"
    fi
  done
done

echo "=== Result ==="
if [ "$failures" -eq 0 ]; then
  echo "All checks passed."
else
  echo "$failures check(s) failed. A node that fails here is reinstalled, not patched."
  exit 1
fi
