#!/usr/bin/env bash
# Shared by local test runs in Docker, the gate and verify-stash.
set -euo pipefail

workers="${AGENT_TEST_WORKERS:-}"
if [[ "$workers" =~ ^[1-9][0-9]*$ ]]; then
  # Go defaults -p to GOMAXPROCS. Only reduce it, in the environment
  # where Go runs (the container can have fewer CPUs than the host).
  default="${GOMAXPROCS:-$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN || echo 1)}"
  if [ "$workers" -lt "$default" ] 2>/dev/null; then
    # Go reads flags in order. Keep configured GOFLAGS and CLI flags last.
    flags="$(go env GOFLAGS)"
    export GOFLAGS="-p=$workers${flags:+ $flags}"
  fi
fi

exec go test "$@"
