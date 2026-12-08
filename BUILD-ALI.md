# Local build of herdr (branch `ali`)

Changes on top of the release tag, all in the client (the screen), none in the server:

1. A chat row in the agent sidebar has a menu: Pin or Unpin, Move up, Move down, Group..., Rename,
   Close, and "Use omp name" on a chat renamed by hand (token `manual`). A right click anywhere on the
   row opens it. Pin, move and group run `~/.local/bin/chats --pane <id> <verb>`; rename and close are
   herdr's own tab actions. The menu reads the `pin`, `mv` and `group` tokens that `chats daemon` sets.
2. Chat rows can be dragged in the agent sidebar. The chat lands above the one it is dropped on when
   dragged up and below it when dragged down, where that section is ordered by hand (an arrow shows the
   side); dropped on a chat of a sorted section it only joins that section (a plus). The drop runs
   `chats --pane <id> drop <target pane> before|after`. A chat is focused on release, not on press.
3. Only the chat's own line takes the focus highlight and clicks; the section title above it and the
   blank line below it (tokens `ghead` and `gap`) do not.
4. The agent panel's title is a "+ new chat" button: it runs `chats new`, which opens a tab in the
   folder of the chat in front and types the command kept as `new_chat` in ~/.config/chats/state.json
   (default `omp`). The spaces footer says "new space" where upstream says "new".
5. The tab bar shows only while the sidebar is collapsed; with the sidebar open the chat list replaces it
   and the panes get the row.
6. With a single space, the spaces list is reduced to its "new / menu" row and the agent list takes
   the rest of the sidebar. A second space brings the list back.

Rebuild and install (the rename keeps a running herdr-chats alive):

    export PATH="$HOME/.cargo/bin:$PATH" ZIG="$HOME/.local/share/zig-0.16.0/zig"
    export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
    cargo build --release --locked
    cp target/release/herdr ~/.local/bin/.herdr-chats.new && mv -f ~/.local/bin/.herdr-chats.new ~/.local/bin/herdr-chats

Moving to a newer herdr: `git fetch --tags && git rebase vX.Y.Z`, then rebuild. The client and the
server must share a protocol version, so update the Homebrew herdr to the same release.

If the Zig step fails to download `translate_c` (codeberg.org down), fetch it from a mirror once; the
pinned hash is checked: `cd vendor/libghostty-vt && zig fetch <tarball url of the same commit>`.
