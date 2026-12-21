#!/bin/bash
# Installs OMP Session Manager for the current user. Safe to run again: it updates in place.
#
#   omp-sessions  the modified herdr                          -> ~/.local/bin/omp-sessions
#   chats         the helper that keeps the chat list         -> ~/.local/bin/chats
#   herdr         a link to omp-sessions, for omp's /fork tab -> ~/.local/bin/herdr
#   sidebar rows  a marked block in herdr's config            -> ~/.config/herdr/config.toml
#   background job that keeps `chats daemon` running          -> ~/Library/LaunchAgents/
#   herdr's omp integration, when omp is installed            -> ~/.omp/agent/extensions/
#
# Options:
#   --no-service   do not install the background job; run `chats daemon` yourself
#   --omp-extras   also install two omp files: grey one-line tool rows and 2 to 4 word chat names
set -euo pipefail

REPO="teshnizi/omp-session-manager"
BUNDLE="omp-session-manager-darwin-arm64.tar.gz"
LABEL="dev.omp-session-manager.chats"
BIN_DIR="$HOME/.local/bin"
HERDR_CONFIG="$HOME/.config/herdr/config.toml"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
OMP_DIR="$HOME/.omp/agent"

usage() {
	cat <<'TEXT'
Usage: install.sh [--no-service] [--omp-extras]

  --no-service   do not install the background job; run `chats daemon` yourself
  --omp-extras   also install two omp files: grey one-line tool rows and 2 to 4 word chat names
TEXT
}

service=1
extras=0
for arg in "$@"; do
	case "$arg" in
		--no-service) service=0 ;;
		--omp-extras) extras=1 ;;
		-h | --help) usage; exit 0 ;;
		*) echo "install.sh: unknown option: $arg" >&2; usage >&2; exit 2 ;;
	esac
done

say() { printf '%s\n' "$*"; }

# Where the files come from: next to this script (a release bundle, or a checkout that has been built),
# else the latest release, downloaded.
src="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
if [ -f "$src/chats" ] && [ -x "$src/omp-sessions" ]; then
	binary="$src/omp-sessions"
elif [ -f "$src/chats" ] && [ -x "$src/../target/release/herdr" ]; then
	binary="$src/../target/release/herdr"
else
	if [ "$(uname -sm)" != "Darwin arm64" ]; then
		say "There is no ready-built program for $(uname -sm). Build it from source: see session-manager/BUILDING.md."
		exit 1
	fi
	work="$(mktemp -d)"
	trap 'rm -rf "$work"' EXIT
	say "Downloading the latest release of $REPO"
	curl -fsSL "https://github.com/$REPO/releases/latest/download/$BUNDLE" | tar -xz -C "$work"
	bash "$work/omp-session-manager/install.sh" "$@"
	exit
fi

if ! /usr/bin/python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then
	say "The helper needs /usr/bin/python3 (3.9 or newer). Install Apple's command line tools: xcode-select --install"
	exit 1
fi

mkdir -p "$BIN_DIR"
# Copy beside the target, then rename: a running omp-sessions keeps its old file until it is restarted.
for pair in "$binary:omp-sessions" "$src/chats:chats"; do
	cp "${pair%%:*}" "$BIN_DIR/.${pair##*:}.new"
	chmod 755 "$BIN_DIR/.${pair##*:}.new"
	mv -f "$BIN_DIR/.${pair##*:}.new" "$BIN_DIR/${pair##*:}"
done
say "Installed $BIN_DIR/omp-sessions and $BIN_DIR/chats"

# omp's `/fork tab` and `/fork pane` run the command `herdr`. The link makes them work without a stock
# herdr installed. A `herdr` file of your own in the same folder is left alone.
if [ ! -e "$BIN_DIR/herdr" ] || [ "$(readlink "$BIN_DIR/herdr" 2>/dev/null)" = "$BIN_DIR/omp-sessions" ]; then
	ln -sfn "$BIN_DIR/omp-sessions" "$BIN_DIR/herdr"
	say "Linked $BIN_DIR/herdr to omp-sessions"
else
	say "Left $BIN_DIR/herdr alone: it is not a link to omp-sessions"
fi

# The sidebar rows: a marked block appended to herdr's config, replaced on update. A config that already
# defines the agent rows outside the block is left alone.
mkdir -p "$(dirname "$HERDR_CONFIG")"
candidate="$(mktemp)"
verdict="$(mktemp)"
/usr/bin/python3 - "$HERDR_CONFIG" "$src/sidebar.toml" "$candidate" >"$verdict" <<'PY'
import os, re, sys

config, block_file, candidate = sys.argv[1:]
block = open(block_file).read().strip() + "\n"
begin, end = block.splitlines()[0].split(" (")[0], block.splitlines()[-1]
if not os.path.exists(config):
    # Wide enough for a chat name next to its status column; the default width is 26.
    text, outcome = "[ui]\nsidebar_width = 40\nsidebar_max_width = 60\n", "created"
else:
    text = open(config).read()
    kept = re.sub(r"\n*^%s.*?^%s\n?" % (re.escape(begin), re.escape(end)), "\n", text, flags=re.S | re.M)
    outcome = "updated" if kept != text else "added"
    text = kept
    if re.search(r"^\[ui\.sidebar\.agents\]", text, flags=re.M):
        print("foreign")
        sys.exit()
with open(candidate, "w") as handle:
    handle.write(text.rstrip("\n") + "\n\n" + block)
print(outcome)
PY
outcome="$(cat "$verdict")"
rm -f "$verdict"
if [ "$outcome" = "foreign" ]; then
	say "Left $HERDR_CONFIG alone: it already sets [ui.sidebar.agents]."
	say "  For the chat list, replace that section with the content of $src/sidebar.toml"
elif ! HERDR_CONFIG_PATH="$candidate" "$BIN_DIR/omp-sessions" config check >/dev/null 2>&1; then
	say "Left $HERDR_CONFIG alone: with the sidebar rows added, herdr reports a config problem:"
	HERDR_CONFIG_PATH="$candidate" "$BIN_DIR/omp-sessions" config check 2>&1 | sed 's/^/  /' || true
else
	if [ -f "$HERDR_CONFIG" ] && [ ! -f "$HERDR_CONFIG.before-omp-session-manager" ]; then
		cp "$HERDR_CONFIG" "$HERDR_CONFIG.before-omp-session-manager"
	fi
	cat "$candidate" >"$HERDR_CONFIG"
	say "Sidebar rows $outcome in $HERDR_CONFIG"
	"$BIN_DIR/omp-sessions" server reload-config >/dev/null 2>&1 || true # only when a server is running
fi
rm -f "$candidate"

if [ "$service" = 1 ]; then
	mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
	sed "s|__HOME__|$HOME|g" "$src/chats.plist" >"$PLIST"
	domain="gui/$(id -u)"
	if launchctl print "$domain/$LABEL" >/dev/null 2>&1; then
		launchctl bootout "$domain/$LABEL" 2>/dev/null || true
		for _ in 1 2 3 4 5 6 7 8 9 10; do # bootout returns before the job is gone
			launchctl print "$domain/$LABEL" >/dev/null 2>&1 || break
			sleep 0.5
		done
	fi
	launchctl bootstrap "$domain" "$PLIST"
	say "Background job $LABEL is running (log: ~/Library/Logs/omp-session-manager.log)"
else
	say "No background job installed. The chat list stays empty until this runs: chats daemon"
fi

if [ -d "$OMP_DIR" ]; then
	if [ ! -f "$OMP_DIR/extensions/herdr-omp-agent-state.ts" ]; then
		if "$BIN_DIR/omp-sessions" integration install omp >/dev/null 2>&1; then
			say "Installed herdr's omp integration (reports each chat's state and session to herdr)"
		else
			say "Could not install herdr's omp integration. Run it yourself: omp-sessions integration install omp"
		fi
	fi
	if [ "$extras" = 1 ]; then
		mkdir -p "$OMP_DIR/extensions"
		for pair in "quiet-tool-rows.ts:extensions/quiet-tool-rows.ts" "TITLE_SYSTEM.md:TITLE_SYSTEM.md"; do
			from="$src/omp/${pair%%:*}"
			to="$OMP_DIR/${pair##*:}"
			if [ ! -e "$to" ]; then
				cp "$from" "$to"
				say "Installed $to"
			elif ! cmp -s "$from" "$to"; then
				say "Kept your own $to (it differs from $from)"
			fi
		done
		say "In omp, /settings: set Tool Activity to Concise and turn on Extension Transcript Presenters."
	fi
else
	say "omp was not found ($OMP_DIR). Install omp, then run: omp-sessions integration install omp"
fi

case ":$PATH:" in
	*":$BIN_DIR:"*) ;;
	*) say "Add $BIN_DIR to your PATH to run the two commands by name." ;;
esac
say "Done. Start it with: omp-sessions"
