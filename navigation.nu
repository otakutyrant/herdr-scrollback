export def route [pane: record, screen: string] {
    let agent = $pane.agent? | default "" | str lowercase
    let blocked = $pane.agent_status? == "blocked"
    let footer = $screen | lines | last 3 | str join " "
    match $agent {
        codex => {
            if $blocked { return "codex" }
            if $footer =~ 'hjkl.*(mark|move)' {
                return "focused"
            }
            [ctrl+x "["]
        }
        grok => {
            if $blocked { return "grok" }
            if $footer =~ "(?i)focus (prompt|input)" { return "focused" }
            [tab]
        }
        agy => {
            if $pane.agent_status? != "idle" or $footer =~ "(?i)next match|prev/next prompt" { return "agy" }
            [esc esc]
        }
        crush => {
            if $blocked or $footer =~ "enter confirm" { return "crush" }
            if $footer =~ "focus editor" { return "focused" }
            [tab]
        }
        kimi | pi | opencode => $agent
        _ => "pager"
    }
}

export def guide [name: string] {
    match $name {
        kimi => [
            "Kimi Code"
            "Ctrl+Up / Ctrl+Down       Previous / next prompt"
            "PageUp / PageDown         Scroll one page"
            "Ctrl+Home / Ctrl+End      First / latest"
            "Ctrl+F                    Search this conversation"
            "Up / Down                 Previous / next match while searching"
            "Esc                       Close search"
            "/copy                     Copy the latest reply"
        ]
        pi => [
            "Pi"
            "Ctrl+Up / Ctrl+Down       Previous / next prompt"
            "PageUp / PageDown         Scroll one page"
            "Ctrl+Home / Ctrl+End      First / latest"
            "Ctrl+Shift+F              Search rendered history"
            "Shift+Enter / Enter       Previous / next match"
            "Esc                       Close search"
            "Ctrl+X                    Copy latest reply or selected /tree message"
        ]
        opencode => [
            "OpenCode"
            "Super+Alt+[ / ]           Previous / next user message"
            "PageUp / PageDown         Scroll one page"
            "Ctrl+Alt+U / D            Scroll half a page"
            "Ctrl+Alt+Y / E            Scroll one line"
            "Home / End                First / latest message"
            "Ctrl+X then y             Copy a message"
            "Ctrl+X then x             Export transcript to your editor"
        ]
        codex => [
            "Codex"
            "Ctrl+X then [             Select transcript"
            "hjkl / w b e              Move by character / word"
            "v / V then y              Select text / lines and copy"
            "/ then n / N              Find and repeat"
            "q                         Close selection"
        ]
        grok => [
            "Grok Build"
            "/vim-mode nav             Enable navigation keys once"
            "Tab                       Focus history or return to prompt"
            "j / k                     Next / previous entry"
            "h / l                     Fold / expand"
            "y                         Copy entry"
        ]
        agy => [
            "Antigravity"
            "Wait for idle with an empty prompt in full-screen mode."
            "Esc twice                 Browse transcript"
            "j / k and g / G           Scroll and jump to ends"
            "[ / ]                     Previous / next prompt"
            "/ then n / N              Find and repeat"
            "q                         Close without rewinding"
        ]
        crush => [
            "Crush"
            "Tab                       Switch chat / editor"
            "j / k and g / G           Scroll and jump to ends"
            "Space                     Fold / expand"
            "y                         Copy"
        ]
    }
}
