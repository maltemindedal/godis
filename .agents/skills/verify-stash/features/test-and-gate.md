# Test and gate

Contributors prove a change with `go test ./...` and the full PR gate `scripts/gate.sh`, which mirrors CI on the Go 1.21 floor.

## Sub-features

- `test` runs `go test -count=1 -json ./...` on the pinned Go toolchain.
- `gate` runs `scripts/gate.sh`, including fresh regular and shuffled race passes. `all` uses these same passes.

## How to get to it (user POV)

- Run `go test ./...` or `scripts/gate.sh` at the repo root.

## Driving it with verify.sh

Preconditions:

- `doctor` passes. For `gate`, `golangci-lint` v2.13.2 is installed.

- **Test.** Run `verify.sh test`. Check the counts (including subtests) and each named skip. Read the corresponding output events in `test.stdout` for reasons. A package without tests does not count as a skipped test.
- **Gate.** Run `verify.sh gate`. Check `gate.exit`, `gate.stderr` and both JSON paths in `gate.stdout`. The helper sets `STASH_GATE_TEST_LOGS` to a new directory for each gate. Normal use of `scripts/gate.sh` keeps its console output.
- **Verifier regression checks.** From the repo root, run `python3 -B .agents/skills/verify-stash/scripts/test_verify.py`. It checks a missing linter and exercises the summary with sample Go events.

## Gotchas

- Read the exit code, not piped output. AGENTS.md records two commits that went in on a failed gate that way.
- A missing or mismatched linter fails both `gate` and `all`. Go test results must be fresh. Compiled packages may come from the build cache.
- Full runs override `-run`, `-skip` and `-short` in `GOFLAGS` so filters from a focused run cannot silently reduce coverage.
- If macOS rejects a Go 1.21.13 binary with `missing LC_UUID load command`, try `GOFLAGS="'-ldflags=-linkmode=external -w'" .agents/skills/verify-stash/scripts/verify.sh all` from the repo root. This uses the system linker and omits DWARF data for that run.
