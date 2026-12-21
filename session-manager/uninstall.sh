#!/bin/bash
# Removes what install.sh installed. Pins, groups and saved names (~/.config/chats/state.json) are kept,
# and so are herdr's own files. The two omp extras are removed only when they are still the installed copies.
set -euo pipefail

LABEL="dev.omp-session-manager.chats"
BIN_DIR="$HOME/.local/bin"
HERDR_CONFIG="$HOME/.config/herdr/config.toml"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
OMP_DIR="$HOME/.omp/agent"
src="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

say() { printf '%s\n' "$*"; }

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
if [ -f "$PLIST" ]; then
	rm -f "$PLIST"
	say "Removed the background job"
fi

if [ -f "$HERDR_CONFIG" ]; then
	/usr/bin/python3 - "$HERDR_CONFIG" <<'PY'
import re, sys

config = sys.argv[1]
text = open(config).read()
kept = re.sub(r"\n*^# omp-session-manager: begin.*?^# omp-session-manager: end\n?", "\n", text, flags=re.S | re.M)
if kept != text:
    open(config, "w").write(kept.rstrip("\n") + "\n")
    print("Removed the sidebar rows from " + config)
PY
	"$BIN_DIR/omp-sessions" server reload-config >/dev/null 2>&1 || true
fi

for pair in "quiet-tool-rows.ts:extensions/quiet-tool-rows.ts" "TITLE_SYSTEM.md:TITLE_SYSTEM.md"; do
	if [ -f "$src/omp/${pair%%:*}" ] && cmp -s "$src/omp/${pair%%:*}" "$OMP_DIR/${pair##*:}" 2>/dev/null; then
		rm -f "$OMP_DIR/${pair##*:}"
		say "Removed $OMP_DIR/${pair##*:}"
	fi
done

if [ "$(readlink "$BIN_DIR/herdr" 2>/dev/null)" = "$BIN_DIR/omp-sessions" ]; then
	rm -f "$BIN_DIR/herdr"
	say "Removed the link $BIN_DIR/herdr"
fi
rm -f "$BIN_DIR/omp-sessions" "$BIN_DIR/chats"
say "Removed $BIN_DIR/omp-sessions and $BIN_DIR/chats"
if [ -f "$OMP_DIR/extensions/herdr-omp-agent-state.ts" ]; then
	say "herdr's omp integration is left in place: $OMP_DIR/extensions/herdr-omp-agent-state.ts"
fi
