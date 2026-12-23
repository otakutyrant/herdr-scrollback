# Agent Navigation and Colored Scrollback for Herdr

Press **Alt+Shift+H** in a [Herdr](https://herdr.dev/) pane to browse its
history. In Codex, for example, press the shortcut, move with `w` or `b`,
select with `v`, and copy with `y`. The agent keeps its full-screen layout
and folded activity groups.

The plugin uses native navigation where available. For agents with direct
navigation keys it opens a shortcut guide. In a shell it opens the pane's
colored output in [nvimpager](https://github.com/lucc/nvimpager).

## Install

On Linux, install Herdr 0.9.5 or later. Make `nu`, `nvimpager` and `nvim`
available on the Herdr server's `PATH`. No build step is required.

```sh
herdr plugin install otakutyrant/herdr-scrollback
```

Add this binding to Herdr's `config.toml`. Replace any existing popup
binding for the same key. Choose **Reload Config** in Herdr.

```toml
[[keys.command]]
key = "alt+shift+h"
type = "plugin_action"
command = "otakutyrant.scrollback.open"
description = "Browse agent history or terminal output"
```

Upgrading from 0.2? The action ID is unchanged. For an unpinned GitHub
installation, run `herdr plugin update otakutyrant.scrollback`.

## Native navigation

Start from the normal prompt with menus and suggestions closed. The action
sends the keys below to the invoking pane. Custom agent keymaps can change
what they do. The plugin never submits a command, changes your input editor,
or switches the agent to inline rendering.

| Agent | Keys sent | How to browse | How to leave |
| --- | --- | --- | --- |
| Codex | `Ctrl+X` then `[` | `hjkl` move, `w b e` move by word, `g G` jump, `/` search, `n N` repeat, `v V` select, `y` copy | `q` |
| Grok Build | `Tab` | `j k` select entries, `H L` jump turns, `h l` fold or expand, `y` copy | `Tab` |
| Crush | `Tab` | `j k` scroll, `J K` jump items, `g G` jump to ends, `Space` fold or expand, `y` copy | `Tab` |
| Antigravity CLI (`agy`) | `Esc` twice | `[ ]` jump prompts, `j k` scroll, `g G` jump to ends, `/` search, `n N` repeat | `q` |

- **Grok Build** needs `/vim-mode nav` once for letter keys. Without it,
  use the arrows. Tab can accept a suggestion when one is visible.
- **Antigravity** needs full-screen rendering (`"altScreenMode": "always"`)
  and an empty prompt. In inline mode the same keys open the rewind picker.
  In transcript mode `r` can rewind the conversation. The plugin sends
  Escape only while Herdr reports the agent idle. A Gemini model running
  in `agy` uses this route. The separate Gemini CLI has different bindings.
- If Herdr reports a blocked agent, the plugin shows its guide instead of
  sending keys. Crush uses a foreground process check and pane input because
  Herdr 0.9.5 does not expose Crush as an automation target.

## Shortcut guides

Press `q` to dismiss the guide before using these keys in the agent.

| Agent | Jump or scroll | Search or copy |
| --- | --- | --- |
| Kimi Code | `Ctrl+Up/Down` prompts, `Ctrl+Home/End` ends | `Ctrl+F` search, `Up/Down` matches, `/copy` latest reply |
| Pi | `Ctrl+Up/Down` prompts, `Ctrl+Home/End` ends | `Ctrl+Shift+F` search on Linux, `Shift+Enter/Enter` matches, `Ctrl+X` copy |
| OpenCode (including DeepSeek) | `Super+Alt+[` and `Super+Alt+]` prompts, `Ctrl+Alt+U/D` half pages | `Ctrl+X` then `y` copy, `Ctrl+X` then `x` export to editor |

## Terminal panes and other programs

The fallback overlay preserves ANSI colors. Search with `/`, move with
`gg` and `G`, and quit with `q`. The plugin requests up to 100,000 rows.
Herdr 0.9.5 caps a single [snapshot](https://github.com/herdrdev/herdr/blob/v0.9.5/src/app/api_helpers.rs#L117)
at 1,000 rows. For unrecognized full-screen applications an ANSI snapshot
may contain only the visible screen. The plugin does not scrape agent logs.

## Check a local checkout

```sh
nu --no-config-file herdr-scrollback.nu --help
nu --no-config-file tests/navigation.nu
nur comments check
```
