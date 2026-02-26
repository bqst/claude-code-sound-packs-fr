#!/usr/bin/env bash
# preview.sh — Preview all sounds of a pack

source "$(dirname "$0")/lib/common.sh"

# ─── Usage ───────────────────────────────────────────────────────────────────
usage() {
  echo -e "${BOLD}Usage:${RESET} ./preview.sh <pack-name> [--installed]"
  echo ""
  echo "Joue séquentiellement les 8 sons d'un pack."
  echo ""
  echo "Options :"
  echo "  --installed   Joue les sons depuis ~/.claude/hooks/sounds/ (version installée)"
  echo ""
  echo -e "${BOLD}Packs disponibles :${RESET}"
  list_packs | while read -r p; do
    echo "  - $p"
  done
  exit 1
}

# ─── Args ────────────────────────────────────────────────────────────────────
[[ $# -lt 1 ]] && usage
PACK="$1"
USE_INSTALLED=false
[[ "${2:-}" == "--installed" ]] && USE_INSTALLED=true

validate_pack "$PACK" || exit 1
check_deps afplay || exit 1

PACK_DIR="$PACKS_DIR/$PACK"
PACK_JSON="$PACK_DIR/pack.json"

separator
print_pack_info "$PACK_JSON"
separator
echo ""

played=0
skipped=0

for event in "${SOUND_EVENTS[@]}"; do
  file=$(jq -r ".sounds.\"$event\".file // empty" "$PACK_JSON")
  label=$(jq -r ".sounds.\"$event\".label // empty" "$PACK_JSON")
  [[ -z "$file" ]] && continue

  if [[ "$USE_INSTALLED" == "true" ]]; then
    sound_path="$SOUNDS_INSTALL_DIR/$PACK/$(basename "$file")"
  else
    sound_path="$PACK_DIR/$file"
  fi

  if [[ -f "$sound_path" ]]; then
    echo -ne "  ${CYAN}▶${RESET}  ${BOLD}$event${RESET} ${DIM}— $label${RESET}"
    afplay "$sound_path" 2>/dev/null
    echo -e " ${GREEN}✓${RESET}"
    ((played++))
  else
    echo -e "  ${YELLOW}○${RESET}  ${BOLD}$event${RESET} ${DIM}— $label${RESET} ${RED}(fichier manquant)${RESET}"
    ((skipped++))
  fi
done

echo ""
separator
if [[ $skipped -eq 0 ]]; then
  success "Preview terminée : ${BOLD}$played${RESET} sons joués."
else
  warn "Preview partielle : ${BOLD}$played${RESET} joués, ${BOLD}$skipped${RESET} manquants."
fi
