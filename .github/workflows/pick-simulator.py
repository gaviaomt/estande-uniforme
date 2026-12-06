#!/usr/bin/env python3
"""Print the UDID of an available iOS Simulator, or nothing if none exist.

Prefers iPhone 17 Pro Max on the newest iOS runtime, then any iPhone Pro Max,
then any iPhone. Empty stdout means the workflow should skip tests.
"""

import json
import re
import subprocess
import sys


def runtime_key(runtime: str) -> tuple[int, int]:
    match = re.search(r"iOS-(\d+)(?:-(\d+))?", runtime)
    if not match:
        return (0, 0)
    major = int(match.group(1))
    minor = int(match.group(2) or 0)
    return (major, minor)


def rank(name: str) -> int:
    lowered = name.lower()
    if lowered == "iphone 17 pro max":
        return 3
    if "pro max" in lowered and "iphone" in lowered:
        return 2
    if "iphone" in lowered:
        return 1
    return 0


def main() -> int:
    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"],
        text=True,
    )
    data = json.loads(raw)
    candidates = []
    for runtime, devices in data.get("devices", {}).items():
        if "ios" not in runtime.lower():
            continue
        for device in devices:
            if not device.get("isAvailable", True):
                continue
            name = device.get("name", "")
            udid = device.get("udid", "")
            if not name or not udid:
                continue
            candidates.append((rank(name), runtime_key(runtime), name, runtime, udid))

    if not candidates:
        print("No available iOS Simulator.", file=sys.stderr)
        return 0

    # Prefer a phone. An iPad-only list is still a simulator, so tests can try it.
    phones = [item for item in candidates if item[0] > 0]
    pool = phones or candidates
    _, _, name, runtime, udid = max(pool, key=lambda item: (item[0], item[1], item[2]))
    print(f"Chosen simulator: {name} ({runtime}) {udid}", file=sys.stderr)
    print(udid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
