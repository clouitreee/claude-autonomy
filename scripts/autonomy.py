#!/usr/bin/env python3
"""
claude-autonomy — Mode & permission manager for Claude Code.

Usage:
    python3 autonomy.py auto          # Autonomous mode (bypass permissions)
    python3 autonomy.py safe          # Safe/normal mode (default permissions)
    python3 autonomy.py toggle        # Toggle between modes
    python3 autonomy.py status        # Show current mode + settings state
    python3 autonomy.py guardrails    # Show active guardrails
    python3 autonomy.py profile <name># Switch to named profile

Supports custom profiles via ~/.claude/.autonomy-profiles.json
"""
import sys
import json
import os
from pathlib import Path
from datetime import datetime

# ── Paths ──────────────────────────────────────────────────────────────────────
CLAUDE_DIR = Path.home() / ".claude"
SETTINGS = CLAUDE_DIR / "settings.json"
STATE_FILE = CLAUDE_DIR / ".autonomy-state"
PROFILES_FILE = CLAUDE_DIR / ".autonomy-profiles.json"
LOG_FILE = CLAUDE_DIR / ".autonomy-log"

# ── Built-in profiles ─────────────────────────────────────────────────────────
BUILTIN_PROFILES = {
    "auto": {
        "defaultMode": "bypassPermissions",
        "label": "AUTONOMOUS",
        "icon": "⚡",
        "description": "Bypass permissions for non-destructive ops",
    },
    "safe": {
        "defaultMode": "default",
        "label": "SAFE",
        "icon": "🔒",
        "description": "Standard confirmation rules apply",
    },
    "paranoid": {
        "defaultMode": "default",
        "label": "PARANOID",
        "icon": "🛡️",
        "description": "Maximum caution — confirm everything",
    },
}


def load_settings() -> dict:
    try:
        return json.loads(SETTINGS.read_text()) if SETTINGS.exists() else {}
    except json.JSONDecodeError:
        backup = SETTINGS.with_suffix(f".json.bak.{datetime.now():%Y%m%d%H%M%S}")
        SETTINGS.rename(backup)
        print(f"[WARN] settings.json corrupted → backed up to {backup.name}")
        return {}


def save_settings(data: dict):
    CLAUDE_DIR.mkdir(parents=True, exist_ok=True)
    tmp = SETTINGS.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(data, indent=2) + "\n")
    tmp.rename(SETTINGS)


def get_state() -> dict:
    try:
        return json.loads(STATE_FILE.read_text()) if STATE_FILE.exists() else {}
    except (json.JSONDecodeError, FileNotFoundError):
        return {}


def save_state(state: dict):
    STATE_FILE.write_text(json.dumps(state, indent=2) + "\n")


def log_transition(from_mode: str, to_mode: str):
    ts = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    entry = f"{ts} | {from_mode} → {to_mode}\n"
    with open(LOG_FILE, "a") as f:
        f.write(entry)


def load_profiles() -> dict:
    profiles = dict(BUILTIN_PROFILES)
    if PROFILES_FILE.exists():
        try:
            custom = json.loads(PROFILES_FILE.read_text())
            profiles.update(custom)
        except json.JSONDecodeError:
            print("[WARN] Custom profiles file corrupted, using built-in only")
    return profiles


def apply_profile(name: str):
    profiles = load_profiles()
    if name not in profiles:
        available = ", ".join(profiles.keys())
        print(f"[ERROR] Unknown profile: {name}")
        print(f"[INFO]  Available: {available}")
        sys.exit(1)

    profile = profiles[name]
    state = get_state()
    old_mode = state.get("profile", "safe")

    # Apply to settings.json
    data = load_settings()
    data.setdefault("permissions", {})["defaultMode"] = profile["defaultMode"]
    save_settings(data)

    # Update state
    state["profile"] = name
    state["last_changed"] = datetime.now().isoformat()
    state["defaultMode"] = profile["defaultMode"]
    save_state(state)

    # Log
    log_transition(old_mode, name)

    icon = profile.get("icon", "→")
    label = profile.get("label", name.upper())
    desc = profile.get("description", "")
    print(f"{icon} [{label}] {desc}")
    print(f"   defaultMode: {profile['defaultMode']}")


def show_status():
    state = get_state()
    data = load_settings()
    profiles = load_profiles()

    current = state.get("profile", "unknown")
    default_mode = data.get("permissions", {}).get("defaultMode", "default")
    last_changed = state.get("last_changed", "never")

    profile_info = profiles.get(current, {})
    icon = profile_info.get("icon", "?")

    print(f"┌─ Claude Autonomy Status ───────────────────┐")
    print(f"│ Profile:     {icon} {current.upper():<30}│")
    print(f"│ defaultMode: {default_mode:<30}│")
    print(f"│ Changed:     {last_changed[:19]:<30}│")
    print(f"├────────────────────────────────────────────┤")

    # Available profiles
    print(f"│ Available profiles:                        │")
    for name, p in profiles.items():
        marker = " ◀" if name == current else ""
        line = f"  {p.get('icon','-')} {name}: {p.get('description','')}"
        print(f"│ {line[:42]:<42}│")

    print(f"└────────────────────────────────────────────┘")

    # Recent transitions
    if LOG_FILE.exists():
        lines = LOG_FILE.read_text().strip().split("\n")[-5:]
        if lines and lines[0]:
            print(f"\nRecent transitions:")
            for line in lines:
                print(f"  {line}")


def show_guardrails():
    print("┌─ Active Guardrails (ALWAYS require confirmation) ─┐")
    guardrails = [
        ("Destructive fs",   "rm, rmdir, shred, dd, mkfs"),
        ("Git force ops",    "push --force, push main/master"),
        ("SQL destructive",  "DROP, TRUNCATE, DELETE without WHERE"),
        ("System config",    "sudo /etc/*, ~/.ssh/*, certs, prod .env"),
        ("Process killing",  "kill -9, pkill, killall"),
        ("Firewall changes", "iptables -F, ufw reset/disable"),
        ("Service disable",  "systemctl disable/mask"),
    ]
    for name, detail in guardrails:
        print(f"│ 🚫 {name:<18} {detail:<33}│")
    print("└────────────────────────────────────────────────────┘")
    print("\nThese guardrails are ALWAYS active regardless of mode.")


def toggle():
    state = get_state()
    current = state.get("profile", "safe")
    new_mode = "safe" if current == "auto" else "auto"
    apply_profile(new_mode)


# ── CLI ────────────────────────────────────────────────────────────────────────
if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else "status"

    if action in ("auto", "safe", "paranoid"):
        apply_profile(action)
    elif action == "toggle":
        toggle()
    elif action == "status":
        show_status()
    elif action == "guardrails":
        show_guardrails()
    elif action == "profile":
        if len(sys.argv) < 3:
            print("[ERROR] Usage: autonomy.py profile <name>")
            sys.exit(1)
        apply_profile(sys.argv[2])
    else:
        print(f"[ERROR] Unknown action: {action}")
        print("Usage: autonomy.py [auto|safe|paranoid|toggle|status|guardrails|profile <name>]")
        sys.exit(1)
