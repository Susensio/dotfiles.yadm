# ADR-0145: Symlink the GTK4 stylesheet to a rendered theme template instead of generating an import

Status: Accepted
Date: 2026-12-07

## Context

Omarchy left GTK4/libadwaita unthemed ([omarchy#7557](https://github.com/omacom/omarchy/issues/7557), with competing pull requests #8408 and #8584 open).
The user stylesheet, `gtk-4.0/gtk.css`, was the lever for restyling it.

GTK4 loaded an `@import` of an absolute `file://` path, but nothing through a relative one, and did not expand `$HOME`.
ADR-0052 had rejected symlinks for the tmux palette, which tmux could source directly.
A generated import in a marked block would have kept other writers' content, at the cost of a bootstrap step and a per-machine path.

## Decision

`omarchy/themed/gtk-4.0.css.tpl` is rendered by Omarchy's template pass, and `gtk-4.0/gtk.css` is a relative symlink to the result, tracked as a `##distro.omarchy` alternate so it does not dangle on other distros.

Window buttons are turned off with the `button-layout` GSettings key, set by a bootstrap step, instead of hidden with CSS, which left their spacing in the headerbar.

## Consequences

A tool that rewrites `gtk.css` (Glassy does) replaces the link with a plain file, and the theme stops following.
Running apps keep the old palette until restarted.
GTK3 is not covered.
`button-layout` also applies to GTK3 apps.
If upstream ships GTK theming, delete the template and the link instead of layering over it.
