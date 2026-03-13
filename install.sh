#!/usr/bin/env bash
#
# claude-autonomy installer
# Usage: curl -fsSL https://raw.githubusercontent.com/USER/claude-autonomy/main/install.sh | bash
#    or: git clone ... && cd claude-autonomy && ./install.sh
#
set -euo pipefail

CLAUDE_DIR="${HOME}/.claude"
COMMANDS_DIR="${CLAUDE_DIR}/commands"
SCRIPTS_DIR="${CLAUDE_DIR}/scripts"

# ── Colors ─────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

header() { echo -e "\n${CYAN}${BOLD}$1${NC}"; }
ok()     { echo -e "  ${GREEN}✓${NC} $1"; }
warn()   { echo -e "  ${YELLOW}!${NC} $1"; }
fail()   { echo -e "  ${RED}✗${NC} $1"; }
info()   { echo -e "  ${BLUE}→${NC} $1"; }

# ── Detect source ─────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "${SCRIPT_DIR}/scripts/autonomy.py" ]]; then
    SOURCE_DIR="${SCRIPT_DIR}"
    info "Installing from local clone: ${SOURCE_DIR}"
else
    # Running from curl pipe — clone to tmp
    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "${TMP_DIR}"' EXIT
    echo -e "${BLUE}Cloning claude-autonomy...${NC}"
    git clone --depth 1 https://github.com/clouitreee/claude-autonomy.git "${TMP_DIR}" 2>/dev/null
    SOURCE_DIR="${TMP_DIR}"
fi

# ── Banner ─────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${CYAN}║       claude-autonomy installer v1.0        ║${NC}"
echo -e "${BOLD}${CYAN}║  Mode & permission manager for Claude Code  ║${NC}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════╝${NC}"

# ── Pre-checks ─────────────────────────────────────────────────────────────────
header "Pre-checks"

if ! command -v python3 &>/dev/null; then
    fail "python3 not found — required for mode switching"
    exit 1
fi
ok "python3 found: $(python3 --version 2>&1)"

if [[ ! -d "${CLAUDE_DIR}" ]]; then
    fail "${CLAUDE_DIR} not found — is Claude Code installed?"
    exit 1
fi
ok "Claude Code directory exists"

# ── Install script ─────────────────────────────────────────────────────────────
header "Installing autonomy engine"

mkdir -p "${SCRIPTS_DIR}"

# Backup existing script if present
if [[ -f "${SCRIPTS_DIR}/autonomy.py" ]]; then
    cp "${SCRIPTS_DIR}/autonomy.py" "${SCRIPTS_DIR}/autonomy.py.bak"
    warn "Existing autonomy.py backed up"
fi

cp "${SOURCE_DIR}/scripts/autonomy.py" "${SCRIPTS_DIR}/autonomy.py"
chmod +x "${SCRIPTS_DIR}/autonomy.py"
ok "autonomy.py → ${SCRIPTS_DIR}/"

# ── Install commands ───────────────────────────────────────────────────────────
header "Installing slash commands"

mkdir -p "${COMMANDS_DIR}"
COMMANDS=(auto safe paranoid toggle mode guardrails)

for cmd in "${COMMANDS[@]}"; do
    src="${SOURCE_DIR}/commands/${cmd}.md"
    dst="${COMMANDS_DIR}/${cmd}.md"

    if [[ -f "${dst}" ]]; then
        # Check if it's ours or user's custom
        if grep -q "autonomy.py" "${dst}" 2>/dev/null; then
            cp "${src}" "${dst}"
            ok "/${cmd} (updated)"
        else
            warn "/${cmd} exists (custom) — skipping (backup: ${cmd}.md.autonomy-new)"
            cp "${src}" "${dst}.autonomy-new"
        fi
    else
        cp "${src}" "${dst}"
        ok "/${cmd} (installed)"
    fi
done

# ── Templates ──────────────────────────────────────────────────────────────────
header "Templates"

TEMPLATES_DIR="${CLAUDE_DIR}/templates"
mkdir -p "${TEMPLATES_DIR}"

cp "${SOURCE_DIR}/templates/CLAUDE.md.template" "${TEMPLATES_DIR}/"
ok "CLAUDE.md.template → ${TEMPLATES_DIR}/"

cp "${SOURCE_DIR}/templates/profiles-example.json" "${TEMPLATES_DIR}/"
ok "profiles-example.json → ${TEMPLATES_DIR}/"

# ── Initialize state ──────────────────────────────────────────────────────────
header "Initializing"

if [[ ! -f "${CLAUDE_DIR}/.autonomy-state" ]]; then
    echo '{"profile":"safe","defaultMode":"default"}' > "${CLAUDE_DIR}/.autonomy-state"
    ok "Initial state: SAFE mode"
else
    ok "State file exists — preserving current mode"
fi

# ── Migrate from old set_mode.py ───────────────────────────────────────────────
if [[ -f "${SCRIPTS_DIR}/set_mode.py" ]]; then
    header "Migration"
    warn "Found old set_mode.py — your existing /autonomo, /normal, /permiso commands"
    info "will continue to work. New commands: /auto, /safe, /paranoid, /toggle, /mode, /guardrails"
    info "To fully migrate, update your CLAUDE.md to reference the new commands"
fi

# ── Summary ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${GREEN}║            Installation complete!            ║${NC}"
echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${BOLD}Available commands:${NC}"
echo -e "    ${CYAN}/auto${NC}       → Autonomous mode (bypass permissions)"
echo -e "    ${CYAN}/safe${NC}       → Safe mode (standard confirmations)"
echo -e "    ${CYAN}/paranoid${NC}   → Paranoid mode (confirm everything)"
echo -e "    ${CYAN}/toggle${NC}     → Quick switch auto ↔ safe"
echo -e "    ${CYAN}/mode${NC}       → Status dashboard"
echo -e "    ${CYAN}/guardrails${NC} → Show safety rails"
echo ""
echo -e "  ${BOLD}Custom profiles:${NC}"
echo -e "    Copy ${CYAN}~/.claude/templates/profiles-example.json${NC}"
echo -e "    to   ${CYAN}~/.claude/.autonomy-profiles.json${NC}"
echo -e "    and customize. Use: ${CYAN}/mode profile <name>${NC}"
echo ""
echo -e "  ${BOLD}CLAUDE.md template:${NC}"
echo -e "    ${CYAN}~/.claude/templates/CLAUDE.md.template${NC}"
echo -e "    Append to your CLAUDE.md for the full autonomy ruleset"
echo ""
