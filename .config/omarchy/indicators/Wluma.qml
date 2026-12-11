import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

// Active while wluma adjusts, as night light is while the filter is on.
// Tooltips name the mode a click switches to, as Night Light / Day Light do.
// Pausing, not stopping the unit: a stop soon after a start hangs for seconds
// and has crashed the daemon, and a paused wluma neither adjusts nor learns.
BarIndicator {
  id: root

  property bool paused: false

  active: !paused
  activeText: "󰃡"
  inactiveText: "󰃡"
  activeTooltipText: "Fixed Brightness"
  inactiveTooltipText: "Auto Brightness"

  function toggle() {
    if (!root.bar) return
    // A daemon that is down cannot be toggled, so start it instead.
    root.bar.run("wluma toggle --all || systemctl --user start wluma")
    paused = !paused
  }

  // wluma streams its status as it changes, so a key binding shows up at once.
  Process {
    id: watch
    running: true
    command: ["wluma", "watch", "--json"]
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var outputs = JSON.parse(line).outputs
          root.paused = outputs.length > 0 && outputs.every(function(o) { return o.paused })
        } catch (error) {
        }
      }
    }
    // Exits with the daemon; until it is back, nothing is adjusting.
    onExited: {
      root.paused = true
      restart.start()
    }
  }

  Timer { id: restart; interval: 3000; onTriggered: watch.running = true }

  onPressed: function() { root.toggle() }
}
