# Stash verification map

The maintained source for verifying Stash's user-facing behavior. Read this index first, then use the feature file as the recipe.

## Baseline preconditions

- Go on `PATH` (1.21 or newer), `python3`, and for `gate` and `all` `golangci-lint` v2.13.2.
- `verify.sh doctor` exits 0.
- Only drive a server that this run launched. Manual launches record `server.pid`. The automated probes manage their own child processes.

## Driving conventions

- Run every step through `.agents/skills/verify-stash/scripts/verify.sh`. Send ad-hoc commands with `scripts/resp.py`.
- Use one `STASH_VERIFY_RUN` id per verification.
- Prefix keys with `verify:`.

## Proof and skip reporting

- Proof is the command, the RESP reply, and for writes a second read or the file on disk.
- Report a SKIP as unverified.

## Feature entry contract

Each feature file has an H1, a paragraph, then `Sub-features`, `How to get to it (user POV)`, `Driving it with verify.sh`, `Gotchas`.

## Features

- [Test and gate](./test-and-gate.md) covers fresh test results, skips and the mandatory PR gate.
- [Strings over RESP](./strings.md) covers PING, SET, GET, INCR and unknown commands.
- [AOF persistence](./aof-persistence.md) covers clean replay, torn-tail recovery and refusal of corrupt data.
- [Event-loop mode](./event-loop.md) checks blocking and immediately satisfiable list operations on the same connection.
