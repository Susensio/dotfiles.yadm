# ADR-0151: Route asroot by the attached clients, popup if any is over SSH, instead of the pane's inherited environment or the client typed at last

Status: Accepted
Date: 2026-12-31

## Context

ADR-0134 chose pkexec or the popup from `SSH_CONNECTION` and `XDG_SESSION_ID` in the agent's own environment.
A pane inherits those from its herdr or tmux server, so a server started at the desk and attached over SSH drew polkit's dialog on an unattended screen.
Following the client whose terminal had input last was tried: focus reports, mouse reports and terminal replies count as input, so an idle desk client could still outrank the phone.

## Decision

This replaces ADR-0134's rule for a local session; the rest of that record stands.

- `asroot` looks at the clients attached to the pane's herdr and tmux, and to whatever those clients run inside.
  If any of them is over SSH, it takes the sudo route.
  A needless popup costs a typed password; a dialog nobody sees hangs the command.
- With no client attached it falls back to the pane's own environment.
- `asroot --tty` takes the sudo route regardless.
- `sudo-askpass` opens in tmux, not herdr, when a tmux server is among its ancestors.

## Consequences

At the desk, the fingerprint returns only once the SSH clients are detached.
With no client attached, such as a hidden scratchpad, a pane started at the desk still gets the dialog.
`herdr --remote` clients were not measured.
