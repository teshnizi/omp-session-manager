# OMP Session Manager

A chat list for [omp](https://github.com/can1357/oh-my-pi) sessions in the terminal: every session you have
open is one row in a sidebar, with its name, whether it is working, finished or waiting for you, and
how long ago it last did something. Pin the ones you care about, group the rest, drag to reorder.

![A terminal window: the chat list on the left with pinned chats, two groups and the rest, and the omp chat in front on the right](session-manager/screenshot.png)

It is [herdr](https://github.com/herdrdev/herdr) (a terminal workspace manager for coding agents) with
a changed sidebar, plus a small helper that fills it. The sessions run inside herdr's server, so they
keep running when you close the window, and you can attach again later.

This is an unofficial fork. It is not affiliated with or endorsed by herdr or omp.

## What you get

- **One row per chat**, named after the chat's title in omp (its icon and title, without the short
  code). A tab you rename by hand keeps your name.
- **A status column**: a spinner while the chat works, a green ✓ when it finished and you have not
  looked yet, a red ● when it waits for you, else the time since its last activity (`12m`, `2h`, `3d`).
- **The chat in front** is marked with a bar and a brighter name.
- **Sections**: PINNED on top, then your groups, then CHATS. Unpinned chats sort latest first; other
  orders are tab order, needs you first, and by name.
- **Right click a chat** for its menu: Pin or Unpin, Group..., Rename, Close, plus Move up and Move
  down where the section is ordered by hand, and Use omp name on a chat you renamed.

  ![The same window with the menu of a pinned chat open](session-manager/screenshot-menu.png)

- **Right click a group's title** to move the group up or down the list. The chats without a group
  (CHATS) move the same way. PINNED stays on top.
- **Drag a chat** onto another to move it into that section, and to that position where the section
  is ordered by hand.
- **"+ new chat"** at the top of the list opens a tab in the folder of the chat in front and starts
  `omp` in it.
- **Forks**: a fork joins its original's group (not pinned), and the original stays open. omp's
  `/fork tab` opens the fork in a new tab. A plain `/fork` turns the chat's own tab into the fork; the
  original then opens again in a new tab right after it, with its pin, group and name.
- **Light and dark**: when the Mac switches appearance, the sidebar and every open omp chat follow
  within a few seconds, also in Terminal.app, which does not announce the change itself, and also
  when the switch happened while the window was closed. For the
  sidebar's own colours to switch, set `auto_switch = true` under `[theme]` in herdr's config.
- **More room**: the tab bar is hidden while the sidebar is open (the list replaces it), and with a
  single space the spaces list shrinks to one row.

## Requirements

- macOS on Apple silicon for the ready-built program. Other machines: [build from
  source](session-manager/BUILDING.md), not tried.
- omp.
- Apple's command line tools (`xcode-select --install`): the helper runs on their Python 3.9.
- A terminal that reports mouse clicks. Tried in Terminal.app only.

## Install

    curl -fsSL https://raw.githubusercontent.com/teshnizi/omp-session-manager/main/session-manager/install.sh | bash

Then start it:

    omp-sessions

The installer puts two commands in `~/.local/bin` (`omp-sessions`, the modified herdr, and `chats`,
the helper) and a link `herdr` to `omp-sessions` there, which omp's `/fork tab` runs (a `herdr` file
of your own in that folder is left alone). It appends a marked block with the sidebar rows to `~/.config/herdr/config.toml` (your
file is saved first as `config.toml.before-omp-session-manager`), starts a background job that keeps
`chats daemon` running, and installs herdr's omp integration if it is missing. Running it again
updates everything in place.

- `--no-service` skips the background job. Run `chats daemon` yourself, or the list stays empty.
- `--omp-extras` also installs two optional omp files, described below.

To pass an option through curl: `curl -fsSL <the URL above> | bash -s -- --omp-extras`.

If you already use herdr: `omp-sessions` reads the same config and talks to the same server as a
stock herdr 0.9.3 to 0.9.5, so you can attach it to sessions that are already running. A config that already
sets `[ui.sidebar.agents]` is left alone, and the installer tells you what to paste.

## Use

Everything herdr does still works; its prefix key is `ctrl+b` and `ctrl+b ?` lists the keys.

|To|Do|
|---|---|
|Start a chat|Click "+ new chat"|
|Open a chat|Click its row|
|Pin, group, rename, close|Right click the row|
|Reorder chats|Drag the row, or Move up and Move down in its menu|
|Reorder groups|Right click the group's title, or `[` and `]` in the keyboard menu|
|Do the same from the keyboard, and change the sort order|`ctrl+b` then `m`|
|Leave, with the chats still running|`ctrl+b` then `q`; `omp-sessions` attaches again|
|See the tab bar|Collapse the sidebar with the « at its bottom|

The `chats` command does the same from a shell: `chats list`, `chats pin`, `chats group <name>`,
`chats sort recent|manual|needs-you|name`, `chats section up|down` (moves the group of the chat it runs in), `chats name restore` (every tab gets back the name it had
before it followed omp). `chats --help` lists the rest.

Pins, groups, the sort order and the command "+ new chat" starts (`new_chat`, default `omp`) are
kept in `~/.config/chats/state.json`.

## Optional omp extras

`--omp-extras` copies two files into `~/.omp/agent`, each only if you do not have one already:

- `extensions/quiet-tool-rows.ts` draws each tool call as one line, the tool's name in blue and what
  it is doing in grey. It needs two omp settings (`/settings`): Tool Activity set to Concise, and
  Extension Transcript Presenters turned on. The rows lose their clock and duration.
- `TITLE_SYSTEM.md` makes omp name new chats in 2 to 4 words, so the names fit the sidebar.

Both apply to chats started afterwards.

## Limits

- A tab without an agent in it is not in the list. With the sidebar open the tab bar is hidden, so
  collapse the sidebar to reach such a tab.
- The list is drawn from values the `chats` daemon sets every second or so. If the list is empty, the
  daemon is not running: see `~/Library/Logs/omp-session-manager.log`.
- Built on herdr 0.9.5. It does not update itself; run the installer again for a newer release.
- The ready-built program is not signed with an Apple developer ID. Installed with the command
  above it runs as is; a copy downloaded with a browser is quarantined by macOS until you clear it
  (`xattr -d com.apple.quarantine <file>`).

## Uninstall

    curl -fsSL https://raw.githubusercontent.com/teshnizi/omp-session-manager/main/session-manager/uninstall.sh | bash

Removes the two commands, the background job and the block in herdr's config. It keeps
`~/.config/chats/state.json` and herdr's own files.

## What is changed, and the license

herdr is Apache-2.0, and so is this fork ([LICENSE](LICENSE)). The changes are in herdr's client only
and are listed in [session-manager/BUILDING.md](session-manager/BUILDING.md); every changed file
carries a comment starting with `Fork (`. herdr's own README is kept as
[README.herdr.md](README.herdr.md). Everything this fork adds outside herdr's source is in
[session-manager/](session-manager/).
