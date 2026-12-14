# AOF persistence

With `--aof`, Stash replays durable writes before accepting connections.

## Sub-features

- `aof-write` records a SET in the AOF file on disk.
- `aof-replay` returns the value for `GET` after a restart on the same AOF.
- `recovery` checks the different startup outcomes for an unfinished last command and corruption in the middle.

## How to get to it (user POV)

- Run `stash --aof appendonly.aof`, write, stop, and start it again with the same flag.

## Driving it with verify.sh

Preconditions:

- `doctor` passes.

- **Persist.** Run `verify.sh persist`. The output shows `PASS AOF on disk records the SET` and `PASS GET after restart returns the AOF value`.
- **Proof.** `appendonly.aof.copy`, `persist-set.*` and `persist-get.*`.
- **Recovery.** Run `verify.sh recovery` or `verify.sh all`. A private server writes `verify:before=one`. After shutdown the probe appends part of a SET for `verify:torn`. Restart must remove only that suffix. After writing `verify:after=two` and restarting again, both complete values must survive and `verify:torn` must be absent.
- **Refusal.** The same probe places an invalid bulk terminator between two complete SETs. Startup must exit 1 without listening, name the exact byte offset and repair guide, and leave the file unchanged.
- **Evidence.** Read `recovery.stdout`, `seed.log`, `repair.log`, `replay.log`, `refusal.log` and the torn, recovered and corrupt `.aof.copy` files.

## Gotchas

- `--dump ""` is passed so shutdown writes no `dump.rdb`. The test proves AOF replay alone.
