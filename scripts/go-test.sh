#!/usr/bin/env bash
# Shared by local test runs in Docker, the gate and verify-stash.
set -euo pipefail

workers="${AGENT_TEST_WORKERS:-}"
if [[ "$workers" =~ ^[1-9][0-9]*$ ]]; then
  # Go defaults -p to GOMAXPROCS. Only reduce it, in the environment
  # where Go runs (the container can have fewer CPUs than the host).
  default="${GOMAXPROCS:-0}"
  if ! [ "$default" -gt 0 ] 2>/dev/null; then
    default="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN || echo 1)"
  fi
  if [ "$workers" -lt "$default" ] 2>/dev/null; then
    flags="${GOFLAGS:-}"
    if [ -z "$flags" ]; then
      # shellcheck source=scripts/pins.sh
      . "$(dirname "${BASH_SOURCE[0]}")/pins.sh"
      flags="$(go_env_value GOFLAGS)"
    fi
    # Go reads flags in order. Keep configured GOFLAGS and CLI flags last.
    export GOFLAGS="-p=$workers${flags:+ $flags}"
  fi
fi

exec go test "$@"
