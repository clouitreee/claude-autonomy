# claude-autonomy

Mode & permission manager for [Claude Code](https://docs.anthropic.com/en/docs/claude-code). Switch between autonomy levels with slash commands while keeping destructive operations behind safety guardrails.

## Why

Claude Code's default permission system is binary: either you confirm everything, or you bypass everything. **claude-autonomy** adds structure:

- **3 built-in modes** with clear behavioral contracts
- **Immutable guardrails** that protect against destructive ops regardless of mode
- **Custom profiles** for team-specific workflows (devops, review, deploy, etc.)
- **Audit log** of every mode transition
- **One-line install** — works alongside your existing Claude Code setup

## Install

```bash
# Option 1: Clone and install
git clone https://github.com/clouitreee/claude-autonomy.git
cd claude-autonomy && ./install.sh

# Option 2: Direct install (curl)
curl -fsSL https://raw.githubusercontent.com/clouitreee/claude-autonomy/main/install.sh | bash
```

## Commands

| Command | Mode | What changes |
|---------|------|--------------|
| `/auto` | ⚡ AUTONOMOUS | `bypassPermissions` — non-destructive ops run without confirmation |
| `/safe` | 🔒 SAFE | `default` — standard confirmation rules (session default) |
| `/paranoid` | 🛡️ PARANOID | `default` + extra caution on all state-modifying ops |
| `/toggle` | ↔️ | Quick switch between AUTO and SAFE |
| `/mode` | 📊 | Status dashboard: current mode, settings, recent transitions |
| `/guardrails` | 🚫 | Show safety rails (always active, never bypassed) |

## Guardrails (always active)

These operations **always** require explicit confirmation, even in AUTONOMOUS mode:

| Category | Operations |
|----------|-----------|
| Destructive fs | `rm`, `rmdir`, `shred`, `dd`, `mkfs` |
| Git force ops | `push --force`, push to `main`/`master` |
| SQL destructive | `DROP`, `TRUNCATE`, `DELETE` without `WHERE` |
| System config | `sudo /etc/*`, `~/.ssh/*`, certs, prod `.env` |
| Process killing | `kill -9`, `pkill`, `killall` |
| Firewall changes | `iptables -F`, `ufw reset/disable` |
| Service disable | `systemctl disable/mask` |

## Custom Profiles

Create `~/.claude/.autonomy-profiles.json`:

```json
{
  "devops": {
    "defaultMode": "bypassPermissions",
    "label": "DEVOPS",
    "icon": "🔧",
    "description": "Full autonomy for infrastructure ops"
  },
  "review": {
    "defaultMode": "default",
    "label": "REVIEW",
    "icon": "👁️",
    "description": "Read-only analysis mode"
  }
}
```

Use with: type `devops` or `review` as argument to the mode commands, or invoke `python3 ~/.claude/scripts/autonomy.py profile devops`.

## CLAUDE.md Template

The install copies a CLAUDE.md template to `~/.claude/templates/CLAUDE.md.template`. Append it to your `~/.claude/CLAUDE.md` to give Claude the behavioral rules that match the mode system:

```bash
cat ~/.claude/templates/CLAUDE.md.template >> ~/.claude/CLAUDE.md
```

## How it works

1. **`autonomy.py`** — Python script that manages `~/.claude/settings.json` permissions
2. **Slash commands** — Markdown files in `~/.claude/commands/` that call the script
3. **State file** — `~/.claude/.autonomy-state` tracks current profile
4. **Audit log** — `~/.claude/.autonomy-log` records every mode transition with timestamp
5. **CLAUDE.md rules** — Behavioral contract that Claude follows per mode

The script atomically updates `settings.json` (write to `.tmp` then rename) to prevent corruption.

## Uninstall

```bash
cd claude-autonomy && ./uninstall.sh
```

Or manually remove the commands and script:
```bash
rm ~/.claude/commands/{auto,safe,paranoid,toggle,mode,guardrails}.md
rm ~/.claude/scripts/autonomy.py
rm ~/.claude/.autonomy-{state,log}
```

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installed
- Python 3.6+
- macOS / Linux

## License

MIT
