# Colored Scrollback for Herdr

Open the focused terminal pane's scrollback in an [nvimpager] overlay.
Search, navigate, and yank colored output with Neovim motions. Closing the
overlay returns focus to the pane that was active when it opened.

[nvimpager]: https://github.com/lucc/nvimpager

## Install

On Linux, install Herdr 0.9.5 or later and make `nu`, `nvimpager`, and `nvim`
available on the Herdr server's `PATH`.

```text
herdr plugin install otakutyrant/herdr-scrollback
```

Add a shortcut to your Herdr `config.toml`.

```toml
[[keys.command]]
key = "alt+shift+h"
type = "plugin_action"
command = "otakutyrant.scrollback.open"
description = "Browse pane scrollback in color"
```

Use Herdr's **Reload Config** action to load the shortcut. Press
`Alt+Shift+h` to browse the focused pane's saved terminal output. Search
with `/` and close the pager with `q`.

Each invocation pipes up to 100,000 rendered rows from Herdr to nvimpager.
Forced pager mode keeps even short captures open until you quit.
