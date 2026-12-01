# ADR-0141: Ring for notifications from a D-Bus watcher instead of patching the Omarchy shell

Status: Accepted
Date: 2026-11-30

## Context

Omarchy's notification daemon draws a toast for every notification on the desktop, Hermes Desktop's session-finished ones included, and plays no sound.
Nothing in `/usr/share/omarchy` plays audio for a notification; the only sound it ships is an opt-in `battery-low.d` hook sample that runs `mpv`.
Qt's notification server has no audio settings, so an app cannot ask for a sound either.
Upstream has no such option to wait for on 2026-11-30: `omarchy-notification-send` in Omarchy master takes no sound argument, and the notifications plugin in master holds no audio call.
Omarchy 3.x could have sounded through mako's `on-notify=exec`, which is what the closed reports of phones-like sounds came from; the 4.x shell replaced mako and with it that hook.
The one upstream request for a sound-carrying notify wrapper ([#3080](https://github.com/omacom/omarchy/issues/3080)) was closed as completed without the option landing, and the sound [#3009](https://github.com/omacom/omarchy/pull/3009) added became the battery hook sample.
The appetite is there: [PR #18747](https://github.com/omacom/omarchy/pull/18747) sits open since 2026-11-13 with the sound in `Service.qml` itself, [PR #20286](https://github.com/omacom/omarchy/pull/20286) makes the low-battery warning audible by default ([issue #20085](https://github.com/omacom/omarchy/issues/20085) reports the silent toast), and community repos carry their own dispatchers and theme sounds.
Neither PR had a maintainer review by 2026-11-30.

Three ways to hear one existed:

- Patch the notifications plugin's `Service.qml` the way [ADR-0114](0114-browser-critical-notification-timeout-patch.md) patches it, carrying [PR #18747](https://github.com/omacom/omarchy/pull/18747) until it merges.
  That is the exact upstream behaviour, and the price is the one ADR-0057 already charges on a file `omarchy update` overwrites: the sound disappears at every update until the post-update bootstrap reapplies the patch, and a drifted shell breaks on a QML syntax error rather than merely losing the sound.
- Watch the shell's own state files, as `omarchy-editor-sync` watches `environment.d`.
  `live.json` changes when a toast closes as well as when it lands, so it would ring twice per notification, and `history.json` is written only after a toast closes, up to its whole lifetime late.
- Watch the `Notify` method call on the session bus, which is exactly one event per notification and touches nothing the package owns.

## Decision

`bootstrap.d/omarchy##distro.omarchy/notification-sound.sh` installs `notification-sound` from its assets into `~/.local/libexec` and enables `notification-sound.service`, a `Restart=always` user service in the graphical session.
The script reads `busctl --user monitor --json=short` for `Notify` calls and plays the theme's arrival event through `canberra-gtk-play -i`, the same player and default event (`message-new-instant`) the upstream PR uses, so the sound follows the XDG sound theme.
It mirrors the PR's sender rules: `suppress-sound` refuses the sound, and a `sound-name` in the spec's charset picks the event instead.
It debounces rather than the PR's leading-edge 200 ms coalescing: arrivals reset a 0.5 s quiet timer and the last one rings when it expires, so a burst is one sound just after it settles, and a stream that never goes quiet rings at most every 1.5 s.
Two knobs at the top of the script select the sound itself: `event` names the theme event, and a non-empty `sound` path plays that file instead and overrides a sender's `sound-name`.
A theme under `~/.local/share/sounds` changes what an event resolves to without touching the repo.
It stays silent while the shell's `quiet.json` reports Do Not Disturb, and it stands down by itself once the plugin sounds arrivals: the step greps the notifications plugin for `canberra-gtk-play` and, finding it, disables the service and exits.

## Consequences

Every toast rings, including Omarchy's own update and maintenance notices.
A sound trails its arrival by up to the debounce window, which is what buys one chime per burst instead of one per card.
Two of the PR's arrival rules cannot be reproduced without the shell's own card map: a non-zero `replaces_id` is taken to mean a card that already sounded, so a sender whose first notification names an id stays silent, and a card the shell treats as a duplicate of one it shows still rings.
Silence under Do Not Disturb is read from the shell's state file rather than from the shell itself, so a sender the shell mutes for another reason still rings, and a shell that moves or reshapes that file silences nothing.
The watcher holds one monitor connection on the session bus and reads the notifications of every app; a machine with the shell absent still rings, since the bus match does not require a toast to be drawn.
It needs `busctl`, `jq` and `canberra-gtk-play` (libcanberra, which nothing else in this repo asks for), and skips with a warning where they are missing.
It silences every arrival under Do Not Disturb, including the criticals the upstream PR sounds, because silence is read before the card's own rules are known.
