# Purpose and scope

Open the focused Herdr pane’s rendered ANSI scrollback in a temporary Page overlay. Preserve the original colors and return focus to the source pane when the pager closes.

# Technical foundation

This project follows Tyrant conventions for comment maintenance. The plugin is a Nushell script driven by Herdr actions. It uses Herdr, Page, and Neovim from the server’s PATH.

# Workflows

Read [README.md](README.md) for runtime requirements and plugin behavior. Use `nu herdr-scrollback.nu --help` to check that the entry point loads.
Use `nur --help` to discover the comment inventory task.

# Implementation details

Read [Comments guide](docs/Comments%20guide.md) before reviewing source
comments. Keep logic tautologies, workaround explanations, excuses, and other
comments by default. Review their labels and status during routine comment work.
Resolve or remove them when the task calls for it.
