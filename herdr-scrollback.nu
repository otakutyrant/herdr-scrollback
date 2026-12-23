use navigation.nu *

# Browse agent history or colored terminal output.
def main [] {
    help main
}

# Navigate the invoking pane or show its shortcut guide.
def "main open" []: nothing -> nothing {
    let pane = $env.HERDR_PANE_ID?
    if $pane == null {
        print --stderr "No focused Herdr pane is available."
        exit 1
    }
    let herdr = $env.HERDR_BIN_PATH

    let info = ^$herdr pane get $pane | from json | get result.pane
    let agent = $info.agent? | default "" | str lowercase
    let screen = if $agent in [codex grok crush agy] {
        ^$herdr pane read $pane --source visible --lines 3
    } else { "" }
    let action = route $info $screen
    if $action == "focused" { return }
    let mode = if ($action | describe | str starts-with "list") {
        let result = if $agent == "crush" {
            let procs = ^$herdr pane process-info --pane $pane | from json | get result.process_info.foreground_processes
            if not ($procs | any {|p| $p.name == "crush" }) {
                error make {msg: "Crush is no longer in the foreground."}
            }
            ^$herdr pane send-keys $pane ...$action | complete
        } else {
            ^$herdr agent send-keys $pane ...$action | complete
        }
        if $result.exit_code == 0 { return }
        print --stderr $result.stderr
        $agent
    } else { $action }

    # #WORKAROUND: Pass the source pane ID explicitly when opening a Herdr overlay.
    # Date: 2026-12-18
    # Status: https://github.com/herdrdev/herdr/discussions/6496 Await overlay targeting that preserves focus and zoom.
    # KNOWLEDGE: Herdr 0.9.5 rejects --target-pane for overlays. If
    # focus moves before opening, the environment preserves the source ID, but
    # closing the overlay restores focus to the pane active at open time.
    # Targeting a zoomed pane instead creates a split and clears any prior zoom.
    let opened = (
        ^$herdr plugin pane open --plugin $env.HERDR_PLUGIN_ID --entrypoint pager --env $"HERDR_SCROLLBACK_SOURCE_PANE=($pane)" --env $"HERDR_SCROLLBACK_GUIDE=($mode)"
        | complete
    )
    if $opened.exit_code != 0 {
        print --stderr $opened.stderr
        exit $opened.exit_code
    }
}

# Display a shortcut guide or the source pane's ANSI snapshot.
def "main view" []: nothing -> string {
    let pane = $env.HERDR_SCROLLBACK_SOURCE_PANE?
    if $pane == null or ($env.HERDR_SOCKET_PATH? == null) {
        print --stderr "Open the pager with the Colored Scrollback plugin action."
        exit 1
    }
    let herdr = $env.HERDR_BIN_PATH
    hide-env --ignore-errors NVIM
    let mode = $env.HERDR_SCROLLBACK_GUIDE? | default "pager"
    if $mode != "pager" {
        let rows = guide $mode
        let title = $"(ansi cyan_bold)($rows.0)  /  History shortcuts(ansi reset)"
        let body = $rows | skip 1 | str join (char newline)
        let footer = "Press q to close this guide, then use these keys in the agent."
        return (
            [$title $body $footer]
            | str join "\n\n"
            | ^nvimpager -p -- --cmd "set nomodeline"
        )
    }
    let capture = (
        ^$herdr pane read $pane --source recent --lines 100000 --format ansi
        | complete
    )
    if $capture.exit_code != 0 {
        print --stderr $capture.stderr
        exit $capture.exit_code
    }

    $capture.stdout | ^nvimpager -p -- --cmd "set nomodeline"
}
