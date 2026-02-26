# Claude Code Sound Packs

## Project overview
Extensible sound packs for Claude Code hooks. Each pack maps 8 Claude Code events to sound files.

## Architecture
- `lib/common.sh` — Shared constants, colors, helpers
- `packs/<pack-name>/pack.json` — Pack metadata + event-to-sound mapping
- `packs/<pack-name>/sources.json` — Documentation of sound file origins
- `packs/<pack-name>/sounds/` — WAV files (user-provided)
- `install.sh` — Copies/converts sounds to `~/.claude/hooks/sounds/<pack>/`
- `activate.sh` — Merges sound hooks into `~/.claude/settings.json`
- `deactivate.sh` — Removes only sound hooks from settings
- `preview.sh` — Plays all sounds of a pack sequentially

## Key conventions
- All scripts source `lib/common.sh` for shared utilities
- Hooks are **appended** to existing arrays in settings.json, never replaced
- Sound hooks are identified by their path containing `~/.claude/hooks/sounds/`
- `jq` is required for JSON manipulation
- `afplay` is used for audio playback (macOS only)
- Async events: SubagentStart, SubagentStop, Notification, TaskCompleted, SessionEnd

## Adding a new pack
1. Create `packs/<pack-name>/` with `pack.json`, `sources.json`, `sounds/`
2. Follow the existing `pack.json` schema
3. Place 8 WAV files in `sounds/` matching the filenames in `pack.json`
