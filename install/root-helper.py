#!/usr/bin/env python3
import json
import os
import pathlib
import pwd
import re
import subprocess
import sys
import time

HOSTS = pathlib.Path("/etc/hosts")
STATE = pathlib.Path("/run/omarchy-deep-work.json")
BEGIN = "# BEGIN OMARCHY DEEP WORK"
END = "# END OMARCHY DEEP WORK"
DOMAIN_RE = re.compile(r"^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$")

def valid_domains(values):
    result = []
    for item in values if isinstance(values, list) else []:
        if not isinstance(item, dict):
            continue
        domain = str(item.get("domain", "")).strip().lower().rstrip(".")
        if item.get("enabled") is True and DOMAIN_RE.fullmatch(domain):
            result.append(domain)
    return sorted(set(result))

def user_config():
    uid = int(os.environ.get("SUDO_UID", os.getuid()))
    home = pathlib.Path(pwd.getpwuid(uid).pw_dir)
    config_path = home / ".config/omarchy-deep-work/config.json"
    try:
        data = json.loads(config_path.read_text())
    except (OSError, json.JSONDecodeError):
        data = {}
    if not config_path.exists():
        defaults = pathlib.Path("/etc/omarchy-deep-work/blocked-sites.txt")
        default_sites = []
        if defaults.exists():
            for raw in defaults.read_text().splitlines():
                domain = raw.strip().lower().removeprefix("*.")
                if domain:
                    default_sites.append({"domain": domain, "enabled": True})
        data["sites"] = default_sites
    focus = max(1, min(240, int(data.get("focus_minutes", 90))))
    rest = max(1, min(60, int(data.get("rest_minutes", 15))))
    return {
        "focus_minutes": focus,
        "rest_minutes": rest,
        "auto_cycle": data.get("auto_cycle", True) is True,
        "sites": valid_domains(data.get("sites", [])),
    }

def read_state():
    try:
        return json.loads(STATE.read_text())
    except (OSError, json.JSONDecodeError):
        return {}

def write_state(state):
    STATE.write_text(json.dumps(state))

def write_hosts(enabled, domains=None):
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
    if enabled and domains:
        kept += ["", BEGIN]
        for domain in domains:
            kept.append(f"0.0.0.0 {domain} www.{domain}")
            kept.append(f":: {domain} www.{domain}")
        kept.append(END)
    HOSTS.write_text("\n".join(kept).rstrip() + "\n")

def cancel_timer():
    subprocess.run([
        "systemctl", "stop",
        "omarchy-deep-work-focus.timer",
        "omarchy-deep-work-rest.timer",\n        "omarchy-deep-work-unblock.timer",
    ], check=False)

def schedule_next(seconds, phase):
    cancel_timer()
    unit = "omarchy-deep-work-" + phase
    subprocess.run([
        "systemd-run", "--quiet", f"--unit={unit}",
        f"--on-active={max(1, int(seconds))}s", "--collect",
        "/usr/local/libexec/omarchy-deep-work-root", "advance"
    ], check=True)

def unblock():
    write_hosts(False)
    STATE.unlink(missing_ok=True)
    cancel_timer()

def start():
    state = read_state()
    if state.get("phase") in ("focus", "rest") and state.get("ends", 0) > time.time():
        print(json.dumps({"ok": True, "already_active": True}))
        return
    config = user_config()
    now = int(time.time())
    seconds = config["focus_minutes"] * 60
    state = {
        "phase": "focus",
        "started": now,
        "ends": now + seconds,
        **config,
    }
    schedule_next(seconds, "focus")
    write_hosts(True, state["sites"])
    write_state(state)
    print(json.dumps({"ok": True, "active": True, "phase": "FOCUS", "ends": state["ends"]}))

def advance():
    state = read_state()
    now = int(time.time())
    if state.get("phase") not in ("focus", "rest") or state.get("ends", 0) > now:
        return
    if state["phase"] == "focus":
        write_hosts(False)
        state["phase"] = "rest"
        seconds = int(state.get("rest_minutes", 15)) * 60
    elif state.get("auto_cycle") is True:
        state["phase"] = "focus"
        seconds = int(state.get("focus_minutes", 90)) * 60
        write_hosts(True, state.get("sites", []))
    else:
        unblock()
        return
    state["ends"] = now + seconds
    write_state(state)
    schedule_next(seconds, state["phase"])

def status():
    state = read_state()
    if state.get("phase") in ("focus", "rest") and state.get("ends", 0) <= time.time():
        advance()
        state = read_state()
    phase = state.get("phase", "off")
    remaining = max(0, int(state.get("ends", 0) or 0) - int(time.time()))
    print(json.dumps({
        "active": phase in ("focus", "rest") and remaining > 0,
        "phase": phase.upper() if phase in ("focus", "rest") and remaining > 0 else "OFF",
        "remaining": remaining,
    }))

def main():
    if os.geteuid() != 0:
        raise SystemExit("This helper must be run as root.")
    command = sys.argv[1] if len(sys.argv) > 1 else "status"
    if command == "start":
        start()
    elif command == "status":
        status()
    elif command == "stop" or command == "unblock":
        unblock()
    elif command == "advance":
        advance()
    else:
        raise SystemExit("Unsupported command.")

if __name__ == "__main__":
    main()
