#!/usr/bin/env bash
# Run selected packages in a fresh container while reusing compiled packages.
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: scripts/docker-test.sh [go test flags] <package>... [go test flags]" >&2
  exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
# shellcheck source=scripts/pins.sh
. scripts/pins.sh
floor="$(pins_prefix=docker-test pinned_go_toolchain)"
root="$(pwd -P)"

# Keep each checkout's cache in its own directory inside the named volume.
# -count=1 bypasses cached test results while keeping the build cache warm.
exec docker run --rm -v "$root:/src:ro" -w /src \
  -v stash-go-build:/go-build -e "GOCACHE=/go-build$root" \
  -e GOTOOLCHAIN="$floor" -e AGENT_TEST_WORKERS "golang:${floor#go}" \
  scripts/go-test.sh -count=1 "$@"
