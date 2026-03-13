---
description: "Autonomous mode — bypass permissions for non-destructive operations"
allowed-tools: Bash(python3 ~/.claude/scripts/autonomy.py auto)
---

Execute: `python3 ~/.claude/scripts/autonomy.py auto`

After execution, respond to the user:
"⚡ **AUTONOMOUS** mode activated. Non-destructive operations run without interruption.
Guardrails remain active: destructive ops (rm, force push, DROP, kill, firewall changes) always require confirmation."
