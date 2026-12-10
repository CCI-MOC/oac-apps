#!/usr/bin/env bash
# Open a pull request for Compliance Operator remediations that are new or
# changed since the last export (MOC-issues #774).
#
# Reads the remediations and rules of the cluster KUBECONFIG points at (a hub
# that scans and does not apply them), runs export-remediations.py
# --changes-only on a fresh clone, and if anything is new or changed commits it
# on a branch and opens a PR that lists the files. Nothing to do: it prints
# that and exits 0, opening nothing.
#
# A person still reviews and merges the PR. This only replaces the person who
# runs the export by hand.
#
# Needs: oc (KUBECONFIG), git, gh (GH_TOKEN), python3 with PyYAML.
#
#   REPO       the repository to open the PR against (default CCI-MOC/oac-apps)
#   PUSH_TO    the repository to push the branch to (default: REPO). Set it to a
#              fork when the token cannot push to REPO.
#   REMEDIATIONS_FILE, RULES_FILE
#              read these instead of asking the cluster (for testing)
#   CLUSTER_NAME  named in the PR text
#   REF        the branch to clone (default main); for testing a change
#   REVIEWERS  comma-separated, passed to gh --reviewer
#   --dry-run  stop before the commit is pushed; print the PR instead
set -euo pipefail

REPO=${REPO:-CCI-MOC/oac-apps}
PUSH_TO=${PUSH_TO:-$REPO}
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git clone -q --depth 1 --branch "${REF:-main}" "https://github.com/${REPO}.git" "$work/repo"
cd "$work/repo"

if [ -n "${REMEDIATIONS_FILE:-}" ] && [ -n "${RULES_FILE:-}" ]; then
  cp "$REMEDIATIONS_FILE" "$work/remediations.json"; cp "$RULES_FILE" "$work/rules.json"
else
  oc get complianceremediation -n openshift-compliance -o json > "$work/remediations.json"
  oc get rules.compliance.openshift.io -n openshift-compliance -o json > "$work/rules.json"
fi

changes=$(python3 scripts/export-remediations.py --all --changes-only \
  --rules "$work/rules.json" charts/compliance-node-hardening/files \
  < "$work/remediations.json" 2>"$work/export.err" || true)
if [ -z "$changes" ]; then
  if grep -q "differ" "$work/export.err"; then
    echo "export stopped:"; cat "$work/export.err"; exit 1
  fi
  echo "no new or changed remediations"
  exit 0
fi

day=$(date -u +%F)
branch="remediations-${day}"
n=$(printf '%s\n' "$changes" | wc -l | tr -d ' ')
title="Update node hardening for ${n} remediation(s) found ${day}"
body=$(printf '%s\n' \
  "The Compliance Operator scan of ${CLUSTER_NAME:-the cluster} found remediations that are new or" \
  "different from the files in charts/compliance-node-hardening/files:" \
  "" "$(printf '%s\n' "$changes" | sed 's#^#- #')" "" \
  "Review each file before merging: a node fix restarts every node" \
  "that takes it, and one file reaches every cluster. Opened by" \
  "scripts/open-remediation-pr.sh. Refs MOC-issues#774.")

if [ "$DRY_RUN" = 1 ]; then
  echo "DRY RUN: would open a PR on ${REPO}"; echo "title: ${title}"; echo; echo "$body"; exit 0
fi

git checkout -q -b "$branch"
git add charts/compliance-node-hardening/files
git commit -q -m "$title" -m "$body"
git push -q "https://github.com/${PUSH_TO}.git" "$branch"
args=(--repo "$REPO" --head "${PUSH_TO%%/*}:${branch}" --base main --title "$title" --body "$body")
[ -n "${REVIEWERS:-}" ] && args+=(--reviewer "$REVIEWERS")
gh pr create "${args[@]}"
