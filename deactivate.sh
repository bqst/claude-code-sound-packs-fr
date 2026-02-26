#!/usr/bin/env bash
# deactivate.sh — Remove sound hooks from ~/.claude/settings.json

source "$(dirname "$0")/lib/common.sh"

check_deps jq || exit 1

# ─── Check active pack ──────────────────────────────────────────────────────
CURRENT_PACK=$(get_active_pack)

if [[ -z "$CURRENT_PACK" ]]; then
  info "Aucun pack de sons n'est actuellement actif."
  exit 0
fi

separator
echo -e "  ${BOLD}Désactivation du pack :${RESET} $CURRENT_PACK"
separator
echo ""

ensure_settings
SOUNDS_PATH_PATTERN="$SOUNDS_INSTALL_DIR/"

removed=0

for event in "${SOUND_EVENTS[@]}"; do
  CLAUDE_SETTINGS_CONTENT=$(cat "$CLAUDE_SETTINGS")

  # Count hooks that will be removed (for this event)
  count_before=$(echo "$CLAUDE_SETTINGS_CONTENT" | jq \
    --arg evt "$event" \
    '(.hooks[$evt] // []) | length')

  # Remove hook matcher groups whose handlers contain the sounds path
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
      | if .hooks[$evt] == [] then del(.hooks[$evt]) else . end
    else
      .
    end
    ')
  echo "$UPDATED" > "$CLAUDE_SETTINGS"

  count_after=$(echo "$UPDATED" | jq \
    --arg evt "$event" \
    '(.hooks[$evt] // []) | length')

  diff=$((count_before - count_after))
  if [[ $diff -gt 0 ]]; then
    success "  $event ${DIM}— hook retiré${RESET}"
    ((removed += diff))
  fi
done

# ─── Clean up empty hooks object ────────────────────────────────────────────
CLAUDE_SETTINGS_CONTENT=$(cat "$CLAUDE_SETTINGS")
UPDATED=$(echo "$CLAUDE_SETTINGS_CONTENT" | jq '
  if .hooks == {} then del(.hooks) else . end
')
echo "$UPDATED" > "$CLAUDE_SETTINGS"

# ─── Remove manifest ────────────────────────────────────────────────────────
rm -f "$ACTIVE_MANIFEST"

echo ""
separator
success "Pack '${BOLD}$CURRENT_PACK${RESET}' désactivé : ${BOLD}$removed${RESET} hooks retirés."
echo -e "${DIM}Les autres hooks dans settings.json sont intacts.${RESET}"
