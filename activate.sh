#!/usr/bin/env bash
# activate.sh — Merge sound hooks into ~/.claude/settings.json

source "$(dirname "$0")/lib/common.sh"

# ─── Usage ───────────────────────────────────────────────────────────────────
usage() {
  echo -e "${BOLD}Usage:${RESET} ./activate.sh <pack-name>"
  echo ""
  echo "Active un pack de sons en ajoutant les hooks dans ~/.claude/settings.json."
  echo "Les hooks existants sont préservés (append, pas replace)."
  echo ""
  echo -e "${BOLD}Packs disponibles :${RESET}"
  list_packs | while read -r p; do
    local_active=""
    [[ "$p" == "$(get_active_pack)" ]] && local_active=" ${GREEN}(actif)${RESET}"
    echo -e "  - $p$local_active"
  done
  exit 1
}

# ─── Args ────────────────────────────────────────────────────────────────────
[[ $# -lt 1 ]] && usage
PACK="$1"

validate_pack "$PACK" || exit 1
check_deps jq || exit 1

PACK_DIR="$PACKS_DIR/$PACK"
PACK_JSON="$PACK_DIR/pack.json"
PACK_SOUNDS_DIR="$SOUNDS_INSTALL_DIR/$PACK"

separator
print_pack_info "$PACK_JSON"
separator
echo ""

# ─── Check sounds are installed ─────────────────────────────────────────────
if [[ ! -d "$PACK_SOUNDS_DIR" ]] || ! ls "$PACK_SOUNDS_DIR"/*.wav &>/dev/null; then
  error "Les sons du pack '${BOLD}$PACK${RESET}' ne sont pas installés."
  echo -e "  ${DIM}Lancez d'abord :${RESET} ${CYAN}./install.sh $PACK${RESET}"
  exit 1
fi

# ─── Deactivate current pack if any ─────────────────────────────────────────
CURRENT_PACK=$(get_active_pack)
if [[ -n "$CURRENT_PACK" ]]; then
  info "Désactivation du pack actif : ${BOLD}$CURRENT_PACK${RESET}"

  ensure_settings
  SOUNDS_PATH_PATTERN="$SOUNDS_INSTALL_DIR/"

  # Remove all hook handlers whose command contains the sounds path
  for event in "${SOUND_EVENTS[@]}"; do
    CLAUDE_SETTINGS_CONTENT=$(cat "$CLAUDE_SETTINGS")
    UPDATED=$(echo "$CLAUDE_SETTINGS_CONTENT" | jq \
      --arg evt "$event" \
      --arg sdir "$SOUNDS_PATH_PATTERN" \
      '
      if .hooks[$evt] then
        .hooks[$evt] |= [
          .[] | select(
            .hooks | all(
              (.command // "") | contains($sdir) | not
            )
          )
        ]
        # Remove empty event arrays
        | if .hooks[$evt] == [] then del(.hooks[$evt]) else . end
      else
        .
      end
      ')
    echo "$UPDATED" > "$CLAUDE_SETTINGS"
  done

  rm -f "$ACTIVE_MANIFEST"
  success "Pack '${BOLD}$CURRENT_PACK${RESET}' désactivé."
  echo ""
fi

# ─── Activate new pack ──────────────────────────────────────────────────────
info "Activation du pack : ${BOLD}$PACK${RESET}"
ensure_settings

activated=0

for event in "${SOUND_EVENTS[@]}"; do
  file=$(jq -r ".sounds.\"$event\".file // empty" "$PACK_JSON")
  label=$(jq -r ".sounds.\"$event\".label // empty" "$PACK_JSON")
  [[ -z "$file" ]] && continue

  sound_path="$PACK_SOUNDS_DIR/$(basename "$file")"

  # Determine if this event should be async
  async_flag=false
  is_async_event "$event" && async_flag=true

  # Build the hook object for this event
  # Structure: matcher group with hooks array containing one handler
  hook_object=$(jq -n \
    --arg cmd "afplay \"$sound_path\"" \
    --argjson async "$async_flag" \
    '{
      "hooks": [
        {
          "type": "command",
          "command": $cmd,
          "async": $async
        }
      ]
    }')

  # Merge into settings: append to existing hooks array for this event
  CLAUDE_SETTINGS_CONTENT=$(cat "$CLAUDE_SETTINGS")
  UPDATED=$(echo "$CLAUDE_SETTINGS_CONTENT" | jq \
    --arg event "$event" \
    --argjson hook "$hook_object" \
    '
    .hooks //= {} |
    .hooks[$event] = ((.hooks[$event] // []) + [$hook])
    ')
  echo "$UPDATED" > "$CLAUDE_SETTINGS"

  mode="sync"
  [[ "$async_flag" == "true" ]] && mode="async"

  success "  ${event} ${DIM}— ${label} (${mode})${RESET}"
  ((activated++))
done

# ─── Write active manifest ──────────────────────────────────────────────────
mkdir -p "$(dirname "$ACTIVE_MANIFEST")"
jq -n \
  --arg name "$PACK" \
  --arg activated_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg pack_dir "$PACK_DIR" \
  '{name: $name, activated_at: $activated_at, pack_dir: $pack_dir}' \
  > "$ACTIVE_MANIFEST"

echo ""
separator
success "Pack '${BOLD}$PACK${RESET}' activé : ${BOLD}$activated${RESET} hooks ajoutés."
echo ""
echo -e "  ${DIM}Pour désactiver :${RESET} ${CYAN}./deactivate.sh${RESET}"
echo -e "  ${DIM}Pour changer :${RESET}    ${CYAN}./activate.sh <autre-pack>${RESET}"
