# Event-loop mode

`--event-loop` serves clients through epoll (Linux) or kqueue (macOS). Every feature must work in both networking modes.

## Sub-features

- `event-loop` distinguishes a rejected blocking operation from one that can complete immediately.

## How to get to it (user POV)

- Start the server with `--event-loop`.

## Driving it with verify.sh

Preconditions:

- Linux or macOS.

- Run `verify.sh event-loop` or `verify.sh all`. On one connection, `BLPOP verify:jobs` on an empty list must return `ERR BLPOP would block; blocking commands are not supported with event-loop networking`.
- `RPUSH verify:jobs task-1` returns 1. The next `BLPOP verify:jobs` returns the pair `verify:jobs`, `task-1`. A final `PING` returns `PONG`.
- Inspect `event-loop.stdout` for raw replies and `event-loop.log` for the server log. To repeat the strings checks manually, use `launch --event-loop`, `drive` and `cleanup` with the same run ID.

## Gotchas

- On other platforms the helper reports a skip because the server would fall back to the default mode.
- CI never runs the macOS kqueue poller. A Linux pass here says nothing about it.
