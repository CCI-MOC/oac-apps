#!/bin/sh
# Undo scripts/pause-app-sync.sh: remove the deny window it added for one app.
# Run it with the same argocd login (or ARGOCD_OPTS) as the pause.

if [ -z "$1" ]; then
  echo "ERROR: you must provide an app name" >&2
  exit 1
fi
app=$1

# A window's ID is its position in the list, so deleting one renumbers the
# rest. Collect every match first and delete from the highest ID down.
ids=$(argocd proj windows list default -o json | jq -r --arg app "$app" '
  to_entries
  | map(select(.value.kind == "deny"
               and .value.schedule == "* * * * *"
               and .value.duration == "24h"
               and .value.applications == [$app]))
  | map(.key) | reverse | .[]') || exit 1

if [ -z "$ids" ]; then
  echo "No pause window for $app (deny, * * * * *, 24h, only that app)." >&2
  exit 1
fi

for id in $ids; do
  argocd proj windows delete default "$id" || exit 1
done

echo "Resumed sync for $app. Remaining windows:"
argocd proj windows list default
