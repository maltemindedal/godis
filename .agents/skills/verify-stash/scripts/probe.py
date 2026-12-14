"""Exercise mode-specific replies and AOF recovery on a private Stash binary."""
from contextlib import contextmanager
from pathlib import Path
import re
import socket
import subprocess
import sys
import tempfile
import time

from resp import frame


def check(sock, stream, command, expected):
    sock.sendall(frame(*command))
    actual = stream.read(len(expected))
    if actual != expected:
        raise AssertionError(f"{command}: got {actual!r}, want {expected!r}")
    print(f"  PASS {' '.join(command)} -> {actual!r}", flush=True)


@contextmanager
def serve(args, work, log):
    with log.open("wb") as output:
        server = subprocess.Popen(args, cwd=work, stdout=output, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 5
            while server.poll() is None and time.monotonic() < deadline:
                match = re.search(rb'msg="Stash listening" address=127\.0\.0\.1:(\d+)', log.read_bytes())
                if match:
                    break
                time.sleep(0.05)
            else:
                raise RuntimeError(f"server did not start, see {log}")

            with socket.create_connection(("127.0.0.1", int(match[1])), timeout=5) as sock:
                with sock.makefile("rb") as stream:
                    yield sock, stream
        finally:
            if server.poll() is None:
                server.terminate()
            try:
                server.wait(timeout=5)
            except subprocess.TimeoutExpired:
                server.kill()
                server.wait()
                raise
        if server.returncode:
            raise RuntimeError(f"server exited {server.returncode}, see {log}")


def event_loop(args, work, art):
    # A fallback to goroutine-per-connection would block on the first BLPOP.
    with serve(args + ["--event-loop"], work, art / "event-loop.log") as client:
        check(*client, ("BLPOP", "verify:jobs"),
              b"-ERR BLPOP would block; blocking commands are not supported with event-loop networking\r\n")
        check(*client, ("RPUSH", "verify:jobs", "task-1"), b":1\r\n")
        check(*client, ("BLPOP", "verify:jobs"), b"*2\r\n$11\r\nverify:jobs\r\n$6\r\ntask-1\r\n")
        check(*client, ("PING",), b"+PONG\r\n")


def recovery(args, work, art):
    aof = work / "appendonly.aof"
    with serve(args, work, art / "seed.log") as client:
        check(*client, ("SET", "verify:before", "one"), b"+OK\r\n")

    prefix = aof.read_bytes()
    torn = prefix + frame("SET", "verify:torn", "value")[:-3]
    (art / "torn.aof.copy").write_bytes(torn)
    aof.write_bytes(torn)
    with serve(args, work, art / "repair.log") as client:
        check(*client, ("GET", "verify:before"), b"$3\r\none\r\n")
        if aof.read_bytes() != prefix:
            raise AssertionError("startup did not trim exactly the unfinished command")
        check(*client, ("SET", "verify:after", "two"), b"+OK\r\n")

    with serve(args, work, art / "replay.log") as client:
        check(*client, ("GET", "verify:before"), b"$3\r\none\r\n")
        check(*client, ("GET", "verify:after"), b"$3\r\ntwo\r\n")
        check(*client, ("GET", "verify:torn"), b"$-1\r\n")
    (art / "recovered.aof.copy").write_bytes(aof.read_bytes())

    # Invalid bulk terminator between two complete commands, not a torn tail.
    damaged = frame("SET", "verify:bad", "x")[:-2] + b"XY"
    corrupt = prefix + damaged + frame("SET", "verify:after", "two")
    (art / "corrupt.aof.copy").write_bytes(corrupt)
    aof.write_bytes(corrupt)
    log = art / "refusal.log"
    with log.open("wb") as output:
        result = subprocess.run(args, cwd=work, stdout=output, stderr=subprocess.STDOUT, timeout=5)
    message = log.read_text()
    if (result.returncode != 1 or "Stash listening" in message
            or f"starting at byte {len(prefix)}," not in message
            or "docs/guides/persistence.md" not in message):
        raise AssertionError(f"expected startup refusal at byte {len(prefix)}, see {log}")
    if aof.read_bytes() != corrupt:
        raise AssertionError("startup modified a corrupt file")
    print(f"  PASS refused corrupt AOF at byte {len(prefix)} and preserved every byte")


if __name__ == "__main__":
    step, binary, artifacts = sys.argv[1:]
    with tempfile.TemporaryDirectory(dir=artifacts) as directory:
        args = [binary, "--host", "127.0.0.1", "--port", "0", "--dump", "", "--aof", "appendonly.aof"]
        {"event-loop": event_loop, "recovery": recovery}[step](args, Path(directory), Path(artifacts))
