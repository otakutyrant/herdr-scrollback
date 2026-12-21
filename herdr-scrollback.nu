# Open the focused Herdr pane's ANSI scrollback in the Neovim-backed Page pager.

def main [] {
    help main
}

# Open the pager overlay for the pane that invoked this action.
def "main open" []: nothing -> nothing {
    let pane = $env.HERDR_PANE_ID?
    if $pane == null {
        print --stderr "No focused Herdr pane is available."
        exit 1
    }
    let herdr = $env.HERDR_BIN_PATH

    # #WORKAROUND: Pass the source pane ID explicitly when opening a Herdr overlay.
    # Date: 2026-12-18
    # Status: https://github.com/herdrdev/herdr/discussions/6496 Await overlay targeting that preserves focus and zoom.
    # EXPLANATION: KNOWLEDGE: Herdr 0.9.5 rejects --target-pane for overlays. If
    # focus moves before opening, the environment preserves the source ID, but
    # closing the overlay restores focus to the pane active at open time.
    # Targeting a zoomed pane instead creates a split and clears any prior zoom.
    let opened = (
        ^$herdr plugin pane open --plugin $env.HERDR_PLUGIN_ID --entrypoint pager --env $"HERDR_SCROLLBACK_SOURCE_PANE=($pane)"
        | complete
    )
    if $opened.exit_code != 0 {
        print --stderr $opened.stderr
        exit $opened.exit_code
    }
}

# Display a snapshot of the originating pane in the overlay.
def "main view" []: nothing -> string {
    let pane = $env.HERDR_SCROLLBACK_SOURCE_PANE?
    if $pane == null or ($env.HERDR_SOCKET_PATH? == null) {
        print --stderr "Open the pager with the Colored Scrollback plugin action."
        exit 1
    }
    let herdr = $env.HERDR_BIN_PATH
    let capture = (
        ^$herdr pane read $pane --source recent --lines 100000 --format ansi
        | complete
    )
    if $capture.exit_code != 0 {
        print --stderr $capture.stderr
        exit $capture.exit_code
    }

    # #WORKAROUND: Append a final newline when Herdr's capture lacks one.
    # Date: 2026-12-18
    # Status: https://github.com/I60R/page/pull/54 Verify unterminated ANSI input once the tested fix (0ece50b) ships.
    # EXPLANATION: KNOWLEDGE: Herdr 0.9.5 can return a capture without a final
    # newline. Page 4.6.3 drops that last line when reading from a pipe.
    let output = if ($capture.stdout | str ends-with (char newline)) {
        $capture.stdout
    } else {
        $capture.stdout + (char newline)
    }
    $output | ^page -n "Herdr scrollback"
}
