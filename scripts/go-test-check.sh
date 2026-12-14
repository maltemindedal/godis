#!/usr/bin/env bash
# Compare help output and exit status without touching the caller's Go settings.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export GOENV="$tmp/goenv" AGENT_TEST_WORKERS=2 GOMAXPROCS=4

# Go exits 2 for -help on the floor toolchain.
help_output() {
  local status=0
  "$@" -help 2>&1 || status=$?
  echo "exit $status"
}

for flags in '-json -short' '-u' '-w' '-changed -short'; do
  for source in shell saved; do
    echo "checking $source GOFLAGS=$flags"
    unset GOFLAGS
    printf 'GOFLAGS=-short\n' >"$GOENV"
    if [ "$source" = shell ]; then
      export GOFLAGS="$flags"
    else
      printf 'GOFLAGS=%s\n' "$flags" >"$GOENV"
    fi
    cp "$GOENV" "$tmp/before"
    help_output go test >"$tmp/direct"
    help_output scripts/go-test.sh >"$tmp/wrapped"
    diff -u "$tmp/direct" "$tmp/wrapped"
    cmp "$tmp/before" "$GOENV"
  done
done
