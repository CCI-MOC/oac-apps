#!/usr/bin/env bash
set -euo pipefail

HELM_DOCS=${HELM_DOCS:-helm-docs}
HELM_DOCS_ARGS=(-c charts -s file -r file -l warning --skip-version-footer)

usage() {
  cat <<'EOF'
Usage: scripts/chart-docs.sh [--check] [CHART_DIR]...

Generate each chart's README.md from its Chart.yaml, values.yaml and
README.md.gotmpl.

  CHART_DIR   Chart directory, such as charts/quay. Default: every chart.
  --check     After generating, list the README.md files that differ from
              what is committed and exit 1 if there are any.

Set HELM_DOCS to the helm-docs binary if it is not on PATH.
EOF
}

die() {
  echo "chart-docs: $*" >&2
  exit 2
}

check=false
args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --check)
      check=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      usage >&2
      die "unknown option: $1"
      ;;
    *)
      args+=("$1")
      ;;
  esac
  shift
done

command -v "$HELM_DOCS" >/dev/null 2>&1 || die "helm-docs not found; set HELM_DOCS"

REPO_ROOT=$(git -C "$(dirname -- "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)

# Chart directories relative to the repository root. Arguments are resolved
# from the caller's directory, so shell path completion works from anywhere.
charts=()
if ((${#args[@]})); then
  for arg in "${args[@]}"; do
    dir=$(cd -- "$arg" 2>/dev/null && pwd -P) || die "not a directory: $arg"
    [[ "$dir" == "$REPO_ROOT"/charts/* ]] || die "not a chart directory: $arg"
    [[ -f "$dir/Chart.yaml" ]] || die "no Chart.yaml in: $arg"
    [[ -f "$dir/values.yaml" ]] || die "chart has no values.yaml: $arg"
    charts+=("${dir#"$REPO_ROOT"/}")
  done
  cd "$REPO_ROOT"
else
  cd "$REPO_ROOT"
  for chart_yaml in charts/*/Chart.yaml; do
    dir=${chart_yaml%/Chart.yaml}
    # A chart without values has nothing to document.
    if [[ -f "$dir/values.yaml" ]]; then
      charts+=("$dir")
    fi
  done
fi

((${#charts[@]})) || die "no charts with a values.yaml found"

# Without a template helm-docs falls back to its built-in layout, which is
# not the one the other charts use.
for dir in "${charts[@]}"; do
  [[ -f "$dir/README.md.gotmpl" ]] ||
    die "no README.md.gotmpl in $dir; copy one from another chart"
done

join() {
  local IFS=,
  echo "$*"
}

# helm-docs exits 0 and only logs a warning when a template or values.yaml
# is broken, so treat any warning as a failure. It also scans every chart
# under the search root even when -g names the ones to generate, and warns
# about charts with no values.yaml; those were filtered out above, so that
# one warning is dropped.
run_helm_docs() {
  local log
  log=$("$HELM_DOCS" "${HELM_DOCS_ARGS[@]}" "$@" 2>&1 |
    grep -v -E 'values\.yaml(: no such file or directory| missing)' || true)
  if [[ -n "$log" ]]; then
    printf '%s\n' "$log" >&2
    echo "chart-docs: helm-docs reported a problem" >&2
    exit 1
  fi
}

run_helm_docs -g "$(join "${charts[@]}")"

if [[ "$check" == true ]]; then
  readmes=()
  for dir in "${charts[@]}"; do
    readmes+=("$dir/README.md")
  done
  drift=$(git status --porcelain -- "${readmes[@]}")
  if [[ -n "$drift" ]]; then
    echo "chart-docs: generated README files are out of date" >&2
    printf '%s\n' "$drift" >&2
    git --no-pager diff -- "${readmes[@]}" >&2
    exit 1
  fi
  echo "chart-docs: README files are up to date"
fi
