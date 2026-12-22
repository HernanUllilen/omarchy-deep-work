#!/usr/bin/env python3
import json
import os
import pathlib
import subprocess
import sys
import time

HOSTS = pathlib.Path("/etc/hosts")
SITES = pathlib.Path("/etc/omarchy-deep-work/blocked-sites.txt")
STATE = pathlib.Path("/run/omarchy-deep-work.json")
BEGIN = "# BEGIN OMARCHY DEEP WORK"
END = "# END OMARCHY DEEP WORK"
FOCUS_SECONDS = 90 * 60

def sites():
    result = []
    for raw in SITES.read_text().splitlines():
        value = raw.strip().lower()
        if value and not value.startswith("#") and all(c.isalnum() or c in ".-" for c in value) and "." in value:
            result.append(value.removeprefix("*."))
    return sorted(set(result))

def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, json.JSONDecodeError):
        return {}

def write_hosts(enabled):
    lines = HOSTS.read_text().splitlines()
    kept, inside = [], False
    for line in lines:
        if line.strip() == BEGIN:
            inside = True
            continue
        if line.strip() == END:
            inside = False
            continue
        if not inside:
            kept.append(line)
    if enabled:
        kept += ["", BEGIN]
        for domain in sites():
            kept.append(f"0.0.0.0 {domain} www.{domain}")
            kept.append(f":: {domain} www.{domain}")
        kept.append(END)
    HOSTS.write_text("\n".join(kept).rstrip() + "\n")

def unblock():
    write_hosts(False)
    STATE.unlink(missing_ok=True)
    subprocess.run(["systemctl", "stop", "omarchy-deep-work-unblock.timer"], check=False)

def start():
    state = read_state()
    if state.get("phase") == "focus" and state.get("ends", 0) > time.time():
        print(json.dumps({"ok": True, "already_active": True}))
        return
    now = int(time.time())
    ends = now + FOCUS_SECONDS
    # Schedule fail-open cleanup before editing /etc/hosts.
    subprocess.run([
        "systemd-run", "--quiet", "--unit=omarchy-deep-work-unblock",
        "--on-active=90min", "/usr/local/libexec/omarchy-deep-work-root", "unblock"
    ], check=True)
    write_hosts(True)
    STATE.write_text(json.dumps({"phase": "focus", "started": now, "ends": ends}))
    print(json.dumps({"ok": True, "active": True, "ends": ends}))

def status():
    state = read_state()
    ends = int(state.get("ends", 0) or 0)
    remaining = max(0, ends - int(time.time()))
    active = state.get("phase") == "focus" and remaining > 0
    if not active and state:
        unblock()
    print(json.dumps({"active": active, "phase": "FOCUS" if active else "OFF", "remaining": remaining}))

def main():
    if os.geteuid() != 0:
        raise SystemExit("This helper must be run as root.")
    command = sys.argv[1] if len(sys.argv) > 1 else "status"
    if command == "start":
        start()
    elif command == "status":
        status()
    elif command == "unblock":
        unblock()
    else:
        raise SystemExit("Unsupported command.")

if __name__ == "__main__":
    main()