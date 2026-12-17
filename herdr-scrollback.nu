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
    # Status: Pending
    # Overlays open over Herdr's active pane. Pass the originating pane to
    # the pager explicitly because the overlay has its own pane ID.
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

    # #WORKAROUND: Hide NVIM to keep Page in the overlay when Herdr was launched from Neovim.
    # Date: 2026-12-18
    # Status: Pending
    hide-env --ignore-errors NVIM
    # #WORKAROUND: Append a final newline when Herdr's capture lacks one.
    # Date: 2026-12-18
    # Status: Pending
    # Herdr can end the capture on an ANSI reset, which Page needs followed by a newline.
    let output = if ($capture.stdout | str ends-with (char newline)) {
        $capture.stdout
    } else {
        $capture.stdout + (char newline)
    }
    $output | ^page -n "Herdr scrollback"
}
