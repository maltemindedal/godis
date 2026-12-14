#!/usr/bin/env bash
# Shared by local test runs in Docker, the gate and verify-stash.
set -euo pipefail

workers="${AGENT_TEST_WORKERS:-}"
if [[ "$workers" =~ ^[1-9][0-9]*$ ]]; then
  # Both go test -p and compiler -c default to runtime.GOMAXPROCS(0).
  # Ask the selected toolchain so Go's CPU quota handling applies. Help
  # exits nonzero. If the format changes, leave Go's default alone.
  default="$({ go tool compile -h 2>&1 || true; } |
    sed -n 's/.*concurrency during compilation.*(default \([0-9][0-9]*\))$/\1/p')"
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
