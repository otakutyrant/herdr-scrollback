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
    # Status: https://github.com/herdrdev/herdr/blob/master/CONTRIBUTING.md A human can request support for targeting the invoking pane in Discussions.
    # Herdr 0.9.5 and preview 47171967debc take overlay context from the pane
    # active at open time. Keep the action's pane ID across focus changes until
    # a supported release can bind the overlay to the invoking pane.
    # https://github.com/herdrdev/herdr/discussions/702 tracks related overlay placement.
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
    # Status: https://github.com/I60R/page/issues/53 Recheck once a Page release preserves the final line at EOF.
    # Herdr 0.9.5 can return ANSI without a final newline. Page 4.6.3 drops
    # the final line of piped input in that case.
    let output = if ($capture.stdout | str ends-with (char newline)) {
        $capture.stdout
    } else {
        $capture.stdout + (char newline)
    }
    # An empty address starts a fresh Neovim in the overlay.
    $output | ^page -a "" -n "Herdr scrollback"
}
