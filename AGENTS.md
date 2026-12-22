# Purpose and scope

Open the focused Herdr pane’s rendered ANSI scrollback in a temporary nvimpager overlay. Preserve the original colors and return focus to the source pane when the pager closes.

# Technical foundation

This project follows Tyrant conventions for comment maintenance. The plugin is a Nushell script driven by Herdr actions. It uses Herdr, nvimpager, and Neovim from the server’s PATH.

# Workflows

Read [README.md](README.md) for runtime requirements and plugin behavior. Use `nu herdr-scrollback.nu --help` to check that the entry point loads.
Use `nur --help` to discover the comment inventory task. Before changing it,
read [nurfile](nurfile) and [the listing script](tasks/list_comments.nu).

# Implementation details

When you change source comments, follow
[Report comment changes](docs/Comments%20guide.md#report-comment-changes) in
your final answer.

Explanation comments are banned, including `EXPLANATION:` and the paired
`EXPLANATION: KNOWLEDGE:` label. Keep only the maintenance constraint under
`KNOWLEDGE:`. Run `nur comments check` to enforce the ban.

Before writing or reviewing source comments, read the classification and
stale comment sections of the [Comments guide](docs/Comments%20guide.md).
For labeled notes, also read the tracking and listing sections. Review Nushell
comment format manually and preserve custom command help.
