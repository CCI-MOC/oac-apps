#!/bin/bash
# Check, or update, the pinned `cli` image of a hub's etcd-backup and
# compliance-results-archive values against the release the hub runs.
#
#   scripts/cli-image-digest.sh [--write] [--kubeconfig FILE] <hub>
#
# <hub> is the directory name under values/. It talks to the hub through
# FILE if given, otherwise through the current oc context, which must be
# that hub's. Without --write nothing is changed: the script prints one line
# per values file, and exits 1 if any pin is not the running release's cli
# image. With --write it rewrites those pins.
#
# The image only supplies bash and coreutils, so an older pin keeps working
# after an upgrade. Run this after one to keep the pin on the release's own
# image, which the openshift ClusterImagePolicy verifies.
set -euo pipefail

usage="usage: $0 [--write] [--kubeconfig FILE] <hub>"
write=0
while [ $# -gt 0 ]; do
  case "$1" in
    --write) write=1; shift ;;
    --kubeconfig)
      [ $# -ge 2 ] || { echo "$usage" >&2; exit 2; }
      [ -f "$2" ] || { echo "no such kubeconfig: $2" >&2; exit 2; }
      export KUBECONFIG="$2"; shift 2 ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) break ;;
  esac
done
hub="${1:-}"
if [ -z "$hub" ] || [ $# -ne 1 ]; then
  echo "$usage" >&2
  exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
files=()
for f in "values/$hub/etcd-backup.yaml" \
         "values/$hub/local-cluster/etcd-backup.yaml" \
         "values/$hub/local-cluster/compliance-results-archive.yaml"; do
  [ -f "$root/$f" ] && files+=("$f")
done
if [ ${#files[@]} -eq 0 ]; then
  echo "no etcd-backup or compliance-results-archive values for '$hub'" >&2
  exit 2
fi

release="$(oc get clusterversion version -o jsonpath='{.status.desired.image}')"
version="$(oc get clusterversion version -o jsonpath='{.status.desired.version}')"

auth="$(mktemp)"
trap 'rm -f "$auth"' EXIT
oc -n openshift-config get secret pull-secret \
  -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d > "$auth"

cli="$(oc adm release info -a "$auth" --image-for=cli "$release")"
echo "$hub runs $version; its cli image is"
echo "  $cli"

stale=0
for f in "${files[@]}"; do
  have="$(sed -n 's/^image: *\([^ #]*\).*/\1/p' "$root/$f")"
  if [ "$have" = "$cli" ]; then
    echo "ok     $f"
  elif [ "$write" -eq 1 ]; then
    sed -i.bak "s|^image: .*|image: $cli|" "$root/$f" && rm -f "$root/$f.bak"
    echo "wrote  $f"
  else
    echo "STALE  $f"
    echo "         pinned $have"
    stale=1
  fi
done
exit "$stale"
