# Colored Scrollback for Herdr

Open the focused terminal pane's scrollback in a temporary [Page] overlay.
Page uses Neovim to display the original terminal colors and lets you search,
navigate, and yank text with normal Neovim motions. Closing Page returns focus
to the original pane.

[Page]: https://github.com/I60R/page

## Install

On Linux, install Herdr 0.9.5 or later and make `nu`, `page`, and `nvim`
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

The plugin reads a snapshot on each invocation and passes it directly to
Page. It requests up to 100,000 rendered rows from Herdr's retained scrollback.
