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
    # Status: https://github.com/herdrdev/herdr/discussions/6496 Await maintainer direction on explicit overlay targeting.
    # Herdr 0.9.5, preview 47171967debc and master fc0f99a reject an overlay
    # target pane and derive context from the active pane at open time.
    # The supported launch environment carries the action's source ID across
    # focus changes, but closing the overlay restores the pane active at open.
    # A targeted zoomed pane creates a split and clears an existing zoom.
    # Remove this once a supported release binds the overlay to the invoking
    # pane and preserves the previous zoom. Implementation PRs are restricted
    # to maintainers and approved contributors under https://github.com/herdrdev/herdr/blob/master/CONTRIBUTING.md.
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
    # Status: https://github.com/I60R/page/pull/54 Release build tested; await upstream merge and distribution.
    # Herdr 0.9.5 can return ANSI without a final newline. Page 4.6.3 drops
    # the final line of piped input in that case (https://github.com/I60R/page/issues/53).
    # The unmerged fix at 0ece50b preserves plain and ANSI input with or without
    # a final newline in an optimized build. The shipped Page and nixpkgs
    # package still use 4.6.3. Remove this after verifying the fixed distributed
    # binary with an unterminated ANSI capture.
    let output = if ($capture.stdout | str ends-with (char newline)) {
        $capture.stdout
    } else {
        $capture.stdout + (char newline)
    }
    # An empty address starts a fresh Neovim in the overlay.
    $output | ^page -a "" -n "Herdr scrollback"
}
