#!/usr/bin/env bash
# Install the Claude Code status line: copy the script and wire it into settings.json.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/.claude/statusline.sh"
SETTINGS="$HOME/.claude/settings.json"

command -v jq >/dev/null || { echo "jq is required (brew install jq)"; exit 1; }

mkdir -p "$HOME/.claude"
cp "$SRC_DIR/statusline.sh" "$DEST"
chmod +x "$DEST"
echo "✓ installed $DEST"

if [ -f "$SETTINGS" ]; then
  tmp=$(mktemp)
  jq '.statusLine = {"type":"command","command":"bash \"$HOME/.claude/statusline.sh\""}' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
else
  echo '{"statusLine":{"type":"command","command":"bash \"$HOME/.claude/statusline.sh\""}}' | jq . > "$SETTINGS"
fi
echo "✓ wired statusLine into $SETTINGS"
echo "Done. Make sure your terminal uses a Nerd Font."
