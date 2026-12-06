#!/usr/bin/env python3
"""Print the UDID of an available iOS Simulator, or nothing if none exist.

Prefers an iPhone. The workflow treats empty output as "skip tests".
"""

import json
import subprocess
import sys


def main() -> int:
    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"],
        text=True,
    )
    data = json.loads(raw)
    iphones = []
    others = []
    for runtime, devices in data.get("devices", {}).items():
        runtime_l = runtime.lower()
        if "ios" not in runtime_l:
            continue
        for device in devices:
            if not device.get("isAvailable", True):
                continue
            name = device.get("name", "")
            udid = device.get("udid", "")
            if not udid:
                continue
            entry = (runtime, name, udid)
            if "iphone" in name.lower():
                iphones.append(entry)
            else:
                others.append(entry)

    chosen = iphones[-1] if iphones else (others[-1] if others else None)
    if chosen is None:
        print("No available iOS Simulator.", file=sys.stderr)
        return 0

    runtime, name, udid = chosen
    print(f"Chosen simulator: {name} ({runtime}) {udid}", file=sys.stderr)
    print(udid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
