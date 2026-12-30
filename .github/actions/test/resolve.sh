#!/usr/bin/env bash
set -euo pipefail

ref=${1:-$(sed -n 's/^ARG BEETS_REF=//p' Dockerfile)}
expected=${2:-}
if [[ $ref =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  if [[ -n $expected && $expected != "${ref#v}" ]]; then
    echo 'The supplied version conflicts with the selected release' >&2
    exit 1
  fi
  expected=${ref#v}
elif ! [[ $ref =~ ^[A-Za-z0-9_][A-Za-z0-9._/-]*$ && $expected =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
     ! git check-ref-format "refs/heads/$ref"; then
  echo 'For a non-release ref supply the expected Beets CLI version (X.Y.Z)' >&2
  exit 1
fi

commit=$(gh api "repos/beetbox/beets/commits/$ref" --jq .sha)
[[ $commit =~ ^[0-9a-f]{40}$ ]]
printf 'ref=%s\nversion=v%s\ncommit=%s\nattempt=%s\n' "$ref" "$expected" "$commit" "$GITHUB_RUN_ATTEMPT" >> "$GITHUB_OUTPUT"
