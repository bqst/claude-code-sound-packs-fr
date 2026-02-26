#!/usr/bin/env bash
# common.sh — Shared constants, colors, and helpers for claude-code-sound-packs

set -euo pipefail

# ─── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# ─── Paths ───────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[1]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR" && pwd)"
# If sourced from lib/, go up one level
[[ "$(basename "$PROJECT_DIR")" == "lib" ]] && PROJECT_DIR="$(dirname "$PROJECT_DIR")"

CLAUDE_DIR="$HOME/.claude"
CLAUDE_SETTINGS="$CLAUDE_DIR/settings.json"
SOUNDS_INSTALL_DIR="$CLAUDE_DIR/hooks/sounds"
ACTIVE_MANIFEST="$CLAUDE_DIR/hooks/sounds/.active-pack.json"
PACKS_DIR="$PROJECT_DIR/packs"

# ─── Events ──────────────────────────────────────────────────────────────────
SOUND_EVENTS=(
  "SessionStart"
  "UserPromptSubmit"
  "Notification"
  "Stop"
  "SubagentStart"
  "SubagentStop"
  "TaskCompleted"
  "SessionEnd"
)

ASYNC_EVENTS=(
  "SubagentStart"
  "SubagentStop"
  "Notification"
  "TaskCompleted"
  "SessionEnd"
)

# ─── Logging helpers ─────────────────────────────────────────────────────────
info()    { echo -e "${BLUE}ℹ${RESET}  $*"; }
success() { echo -e "${GREEN}✓${RESET}  $*"; }
warn()    { echo -e "${YELLOW}⚠${RESET}  $*"; }
error()   { echo -e "${RED}✗${RESET}  $*" >&2; }

# ─── Helpers ─────────────────────────────────────────────────────────────────

# List available packs (directory names under packs/)
list_packs() {
  local packs=()
  for dir in "$PACKS_DIR"/*/; do
    [[ -f "$dir/pack.json" ]] && packs+=("$(basename "$dir")")
  done
  printf '%s\n' "${packs[@]}"
}

# Validate that a pack exists and has required files
validate_pack() {
  local pack="$1"
  local pack_dir="$PACKS_DIR/$pack"

  if [[ ! -d "$pack_dir" ]]; then
    error "Pack '${BOLD}$pack${RESET}' not found in $PACKS_DIR"
    return 1
  fi

  if [[ ! -f "$pack_dir/pack.json" ]]; then
    error "Pack '${BOLD}$pack${RESET}' is missing pack.json"
    return 1
  fi

  return 0
}

# Check required dependencies
check_deps() {
  local missing=()
  for cmd in "$@"; do
    command -v "$cmd" &>/dev/null || missing+=("$cmd")
  done

  if [[ ${#missing[@]} -gt 0 ]]; then
    error "Missing dependencies: ${BOLD}${missing[*]}${RESET}"
    echo -e "  Install with: ${CYAN}brew install ${missing[*]}${RESET}"
    return 1
  fi
}

# Get the currently active pack name (or empty string)
get_active_pack() {
  if [[ -f "$ACTIVE_MANIFEST" ]]; then
    jq -r '.name // empty' "$ACTIVE_MANIFEST" 2>/dev/null || true
  fi
}

# Check if an event should be async
is_async_event() {
  local event="$1"
  for async_event in "${ASYNC_EVENTS[@]}"; do
    [[ "$event" == "$async_event" ]] && return 0
  done
  return 1
}

# Ensure settings.json exists with minimal structure
ensure_settings() {
  mkdir -p "$CLAUDE_DIR"
  if [[ ! -f "$CLAUDE_SETTINGS" ]]; then
    echo '{}' > "$CLAUDE_SETTINGS"
    info "Created $CLAUDE_SETTINGS"
  fi
}

# Print a separator line
separator() {
  echo -e "${DIM}$(printf '─%.0s' {1..50})${RESET}"
}

# Print pack info from pack.json
print_pack_info() {
  local pack_json="$1"
  local display_name game faction lang description
  display_name=$(jq -r '.displayName' "$pack_json")
  game=$(jq -r '.game' "$pack_json")
  faction=$(jq -r '.faction // "—"' "$pack_json")
  lang=$(jq -r '.language' "$pack_json")
  description=$(jq -r '.description' "$pack_json")

  echo -e "  ${BOLD}$display_name${RESET}"
  echo -e "  ${DIM}$description${RESET}"
  echo -e "  ${DIM}Game:${RESET} $game  ${DIM}Faction:${RESET} $faction  ${DIM}Lang:${RESET} $lang"
}
