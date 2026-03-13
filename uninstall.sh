#!/usr/bin/env bash
#
# claude-autonomy uninstaller
#
set -euo pipefail

CLAUDE_DIR="${HOME}/.claude"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}Uninstalling claude-autonomy...${NC}"

COMMANDS=(auto safe paranoid toggle mode guardrails)
for cmd in "${COMMANDS[@]}"; do
    f="${CLAUDE_DIR}/commands/${cmd}.md"
    if [[ -f "$f" ]] && grep -q "autonomy.py" "$f" 2>/dev/null; then
        rm "$f"
        echo -e "  ${GREEN}✓${NC} Removed /${cmd}"
    fi
done

for f in autonomy.py; do
    if [[ -f "${CLAUDE_DIR}/scripts/${f}" ]]; then
        rm "${CLAUDE_DIR}/scripts/${f}"
        echo -e "  ${GREEN}✓${NC} Removed scripts/${f}"
    fi
done

for f in .autonomy-state .autonomy-log .autonomy-profiles.json; do
    if [[ -f "${CLAUDE_DIR}/${f}" ]]; then
        rm "${CLAUDE_DIR}/${f}"
        echo -e "  ${GREEN}✓${NC} Removed ${f}"
    fi
done

echo -e "\n${GREEN}${BOLD}Uninstalled.${NC} Your settings.json and CLAUDE.md were not modified."
echo -e "${YELLOW}Note:${NC} If you added the autonomy template to CLAUDE.md, remove it manually."
