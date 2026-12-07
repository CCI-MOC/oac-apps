#!/bin/bash
# Argo CD's resource health checks are Lua, so their cases are Lua too. Any
# charts/*/tests/*_test.lua exits non-zero on failure and prints its own cases.
set -euo pipefail

lua=""
for candidate in lua lua5.4 lua5.3 luajit; do
  if command -v "$candidate" >/dev/null 2>&1; then
    lua="$candidate"
    break
  fi
done
if [ -z "$lua" ]; then
  echo "no lua interpreter found (tried lua, lua5.4, lua5.3, luajit)" >&2
  exit 1
fi

status=0
while IFS= read -r test; do
  echo "== $test"
  "$lua" "$test" || status=1
done < <(find ./charts -path '*/tests/*_test.lua' | sort)
exit "$status"
