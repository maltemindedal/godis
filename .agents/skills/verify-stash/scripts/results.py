"""Summarize go test -json. Exit 3 for skips and 1 for failed or missing tests."""
import json
import sys
from collections import Counter


def report(path):
    counts = Counter()
    with open(path, encoding="utf-8") as events:
        for line in events:
            event = json.loads(line)
            action = event["Action"]
            test = event.get("Test")
            package = event["Package"]
            if not test and action == "output" and event["Output"].rstrip().endswith("(cached)"):
                print(f"  FAIL cached result for {package}")
                counts["cached"] += 1
            if action not in ("pass", "fail", "skip"):
                continue
            if not test:
                # A package with no test files also emits a package-level skip.
                if action == "fail":
                    print(f"  FAIL package {package}")
                    counts["failed_packages"] += 1
                continue
            counts[action] += 1
            if action != "pass":
                print(f"  {action.upper()} {package} {test}")

    print(f"  {path}: {counts['pass']} passed, {counts['skip']} skipped, "
          f"{counts['fail']} failed (including subtests), "
          f"{counts['failed_packages']} failed packages, {counts['cached']} cached")
    if not counts["pass"]:
        print("  FAIL no passing tests recorded")
    if counts["fail"] or counts["failed_packages"] or counts["cached"] or not counts["pass"]:
        return 1
    return 3 if counts["skip"] else 0


if __name__ == "__main__":
    sys.exit(report(sys.argv[1]))
