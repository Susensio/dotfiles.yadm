---
name: gui-testing
user-invocable: false
description: Use to run a standalone Wayland GUI app headlessly, send input, and screenshot it without disturbing the desktop session.
---

# GUI testing

Test GUI apps in a private headless sway, so no window or input reaches the person's Hyprland session.

```bash
id=$(scripts/gui-test spawn "zenity --question --text=hi")
sleep 2
scripts/gui-test capture "$id"            # prints a png path; read it
scripts/gui-test click "$id" 706 468      # screenshot coordinates
scripts/gui-test wtype "$id" -- "text"
scripts/gui-test wtype "$id" -M ctrl -k s -m ctrl
scripts/gui-test status "$id"             # exit code and app output
scripts/gui-test kill "$id"
```

- Kill the instance on every exit path, including failures.
- Claude Code's sandbox blocks the private D-Bus socket: run `gui-test` unsandboxed from the first call.
- Sleep after spawning and after input, then capture to confirm the effect.
- Use this for behaviour the app owns. Hyprland window rules, keybinds, the bar and other compositor behaviour cannot be tested in sway.
- The app gets its own runtime directory and D-Bus session, but shares `$HOME`: use a scratch profile or config directory if the app writes state.
- There is no X11, audio or desktop portal setup; an app that needs one is out of scope.
