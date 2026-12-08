# Building from source

`omp-sessions` is herdr built from this branch. The branch is herdr's release tag plus the changes
listed below, all in the client (the part that draws the screen). The server is unchanged, so
`omp-sessions` can attach to a server started by a stock herdr of the same release, and the other way
round.

## Changes to herdr

Every changed file carries a comment starting with `Fork (`.

1. A chat row in the agent sidebar has a menu: Pin or Unpin, Move up, Move down, Group..., Rename,
   Close, and "Use omp name" on a chat renamed by hand. A right click anywhere on the row opens it.
   Pin, move and group run `~/.local/bin/chats --pane <id> <verb>`; rename and close are herdr's own
   tab actions. The menu reads the `pin`, `mv`, `group` and `manual` tokens that `chats daemon` sets.
   A section title has a menu too, on a right click: Move group up, Move group down, as far as the
   `gmv` token of the section's first chat allows. They run `chats --pane <id> section up|down`.
2. Chat rows can be dragged in the agent sidebar. The chat lands above the one it is dropped on when
   dragged up and below it when dragged down, where that section is ordered by hand (an arrow shows the
   side); dropped on a chat of a sorted section it only joins that section (a plus). The drop runs
   `chats --pane <id> drop <target pane> before|after`. A chat is focused on release, not on press.
3. Only the chat's own line takes the focus highlight and clicks; the section title above it and the
   blank line below it (tokens `ghead` and `gap`) do not. The chat in front also gets an accent bar at
   the left edge and its name in the main text color, bold: the highlight band alone vanishes on a
   terminal whose background is close to the theme's row color.
4. The agent panel's title is a "+ new chat" button: it runs `chats new`, which opens a tab in the
   folder of the chat in front and types the command kept as `new_chat` in
   `~/.config/chats/state.json` (default `omp`). The spaces footer says "new space" where herdr says
   "new".
5. The tab bar shows only while the sidebar is collapsed; with the sidebar open the chat list replaces
   it and the panes get the row.
6. With a single space, the spaces list is reduced to its "new space / menu" row and the agent list
   takes the rest of the sidebar. A second space brings the list back.
7. Light and dark: a terminal that does not report an appearance change (Terminal.app) is asked for its
   foreground and background every 5 seconds. When they change, the theme switches (with
   `auto_switch`) and the panes are told, so an open omp chat repaints in its matching theme.
   Two seconds after a new background is learned, also right after start, `chats appearance` tells
   each omp chat to read the terminal's colors again: herdr's server reports a change to a pane only
   when it knew the previous appearance, which it does not for a client that just started.
8. Build only: `SDKROOT`, when set, names the SDK for the libghostty-vt library link
   (`vendor/libghostty-vt/pkg/apple-sdk/native_link.zig`). See "Linker errors" below.

## Build

Needs Rust (the version in `rust-toolchain.toml`; rustup installs it by itself) and Zig 0.16.0.

    export ZIG=/path/to/zig-0.16.0/zig        # when `zig` on your PATH is another version
    cargo build --release --locked
    session-manager/install.sh                 # installs target/release/herdr as omp-sessions

## Linker errors on macOS

If the build stops with `tapi error: malformed file ... MacOSX27.0.sdk ... unknown architecture`, the
Command Line Tools on the machine ship an SDK newer than their linker can read. Point the build at
an older SDK that is installed:

    export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk

## A dependency that will not download

The Zig step fetches `translate_c` from codeberg.org. When that host is down, fetch the same commit
from a mirror once; Zig checks it against the pinned hash:

    cd vendor/libghostty-vt && zig fetch <tarball URL of the commit named in build.zig.zon>

## Moving to a newer herdr

    git fetch upstream --tags
    git rebase vX.Y.Z

`README.md` conflicts whenever herdr changes its own: keep this repository's `README.md` and take
herdr's text into `README.herdr.md`. The client and the server must share a protocol version, so a
stock herdr used alongside must be the same release.
