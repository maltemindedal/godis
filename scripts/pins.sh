# shellcheck shell=bash
# Shared by the development scripts and verify-stash. Run from the repo root.
# Each function prints the value, or names the problem on stderr and returns 1.

pins_say() {
  printf '%s: %s\n' "${pins_prefix:-pins}" "$*" >&2
}

# The floor toolchain is named once, in gate.sh.
pinned_go_toolchain() {
  local floor
  floor="$(sed -n 's/^floor=\(go[0-9][0-9.]*\)$/\1/p' scripts/gate.sh)"
  if [ -z "$floor" ]; then
    pins_say "cannot read the floor toolchain from scripts/gate.sh"
    return 1
  fi
  printf '%s\n' "$floor"
}

# The golangci-lint version ci.yml pins, so ci.yml stays the one place that says it.
pinned_lint_version() {
  local want
  want="$(sed -n '/golangci\/golangci-lint-action/,/^ *- /s/^ *version: *\(v[0-9][0-9.]*\).*$/\1/p' .github/workflows/ci.yml)"
  case "$want" in
    *$'\n'*)
      pins_say "more than one golangci-lint version in .github/workflows/ci.yml: $want"
      return 1
      ;;
    v[0-9]*.[0-9]*.[0-9]*) printf '%s\n' "$want" ;;
    *)
      pins_say "no golangci-lint version found under golangci-lint-action in .github/workflows/ci.yml"
      return 1
      ;;
  esac
}

# GOFLAGS also applies to go env. Force a read-only, plain-text query
# even with -u, -w or -json. Go 1.21 lacks -changed.
go_env_value() {
  go env -u=false -w=false -json=false -changed=false "$1" 2>/dev/null ||
    go env -u=false -w=false -json=false "$1"
}

# Exit 0 when the go on PATH is 1.21 or newer. Older go ignores GOTOOLCHAIN, so it
# would silently run itself instead of the floor.
go_honours_gotoolchain() {
  local v major minor
  v="$(GOTOOLCHAIN=local go_env_value GOVERSION 2>/dev/null)" || v=""
  v="${v#go}"
  major="${v%%.*}"
  minor="${v#*.}"
  minor="${minor%%[!0-9]*}"
  case "$major$minor" in
    '' | *[!0-9]*)
      pins_say "cannot read the go version from 'go env GOVERSION' (got '$v')"
      return 1
      ;;
  esac
  if [ "$major" -lt 1 ] || { [ "$major" -eq 1 ] && [ "$minor" -lt 21 ]; }; then
    pins_say "go $v is on PATH; Go >= 1.21 is required because older go ignores GOTOOLCHAIN"
    return 1
  fi
}

# The pinned upstream installer for a golangci-lint tag. It verifies the release
# archive against the release checksums.
lint_installer_url() {
  printf 'https://raw.githubusercontent.com/golangci/golangci-lint/%s/install.sh\n' "$1"
}
