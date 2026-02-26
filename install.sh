#!/usr/bin/env bash
# install.sh — Install sound files for a pack into ~/.claude/hooks/sounds/

source "$(dirname "$0")/lib/common.sh"

# ─── Usage ───────────────────────────────────────────────────────────────────
usage() {
  echo -e "${BOLD}Usage:${RESET} ./install.sh <pack-name>"
  echo ""
  echo "Copie les fichiers sons d'un pack vers ~/.claude/hooks/sounds/<pack>/"
  echo "Si un dossier raw/ existe, convertit via ffmpeg avant de copier."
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

validate_pack "$PACK" || exit 1

PACK_DIR="$PACKS_DIR/$PACK"
PACK_JSON="$PACK_DIR/pack.json"
RAW_DIR="$PACK_DIR/raw"
SOUNDS_DIR="$PACK_DIR/sounds"
INSTALL_DIR="$SOUNDS_INSTALL_DIR/$PACK"

separator
print_pack_info "$PACK_JSON"
separator
echo ""

# ─── Workflow 2: Convert raw/ → sounds/ (if raw/ exists) ────────────────────
if [[ -d "$RAW_DIR" ]] && ls "$RAW_DIR"/*.wav &>/dev/null 2>&1 || ls "$RAW_DIR"/*.mp3 &>/dev/null 2>&1; then
  check_deps ffmpeg || exit 1

  info "Dossier raw/ détecté — conversion via ffmpeg..."
  mkdir -p "$SOUNDS_DIR"

  # Read source mappings from sources.json
  for event in "${SOUND_EVENTS[@]}"; do
    target_file=$(jq -r ".sounds.\"$event\".file // empty" "$PACK_JSON")
    [[ -z "$target_file" ]] && continue

    target_name=$(basename "$target_file")
    source_file=$(jq -r ".files.\"$target_name\".source // empty" "$PACK_DIR/sources.json" 2>/dev/null)

    if [[ -n "$source_file" ]] && [[ -f "$RAW_DIR/$source_file" ]]; then
      info "  Converting: $source_file → $target_name"
      ffmpeg -y -i "$RAW_DIR/$source_file" \
        -acodec pcm_s16le -ac 1 -ar 22050 \
        "$SOUNDS_DIR/$target_name" \
        -loglevel warning
    fi
  done
  success "Conversion terminée."
  echo ""
fi

# ─── Workflow 1: Copy sounds/ → install dir ─────────────────────────────────
if [[ ! -d "$SOUNDS_DIR" ]] || ! ls "$SOUNDS_DIR"/*.wav &>/dev/null; then
  error "Aucun fichier .wav trouvé dans $SOUNDS_DIR"
  echo ""
  echo -e "  ${DIM}Placez vos fichiers WAV dans :${RESET}"
  echo -e "  ${CYAN}$SOUNDS_DIR/${RESET}"
  echo ""
  echo -e "  ${DIM}Fichiers attendus :${RESET}"
  for event in "${SOUND_EVENTS[@]}"; do
    file=$(jq -r ".sounds.\"$event\".file // empty" "$PACK_JSON")
    label=$(jq -r ".sounds.\"$event\".label // empty" "$PACK_JSON")
    [[ -n "$file" ]] && echo -e "  ${CYAN}$(basename "$file")${RESET}  ${DIM}— $label${RESET}"
  done
  exit 1
fi

info "Installation des sons vers $INSTALL_DIR/"
mkdir -p "$INSTALL_DIR"

installed=0
missing=0

for event in "${SOUND_EVENTS[@]}"; do
  file=$(jq -r ".sounds.\"$event\".file // empty" "$PACK_JSON")
  [[ -z "$file" ]] && continue

  src="$PACK_DIR/$file"
  dst="$INSTALL_DIR/$(basename "$file")"

  if [[ -f "$src" ]]; then
    cp "$src" "$dst"
    success "  $(basename "$file")"
    ((installed++))
  else
    warn "  $(basename "$file") — fichier manquant"
    ((missing++))
  fi
done

echo ""
separator
if [[ $missing -eq 0 ]]; then
  success "Installation terminée : ${BOLD}$installed${RESET} sons installés."
else
  warn "Installation partielle : ${BOLD}$installed${RESET} installés, ${BOLD}$missing${RESET} manquants."
fi

echo ""
echo -e "  ${DIM}Prochaine étape :${RESET}"
echo -e "  ${CYAN}./activate.sh $PACK${RESET}"
