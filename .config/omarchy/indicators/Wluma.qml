import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

// Active while wluma is stopped, so the exception shows like stay awake does.
// Tooltips name the mode a click switches to, as Night Light / Day Light do.
BarIndicator {
  id: root

  property bool stopped: false

  active: stopped
  activeText: "󰃡"
  inactiveText: "󰃡"
  activeTooltipText: "Auto Brightness"
  inactiveTooltipText: "Fixed Brightness"

  function toggle() {
    if (!root.bar) return
    root.bar.run("systemctl --user " + (stopped ? "start" : "stop") + " wluma.service")
    stopped = !stopped
    recheck.restart()
  }

  Component.onCompleted: probe.running = true

  Process {
    id: probe
    command: ["systemctl", "--user", "is-active", "--quiet", "wluma.service"]
    onExited: function(code) { root.stopped = code !== 0 }
  }

  // The unit's own property changes, so a key binding or a terminal shows up at
  // once; the slow poll only covers the monitor dying.
  Process {
    id: watch
    running: true
    command: ["busctl", "--user", "--match",
      "type='signal',sender='org.freedesktop.systemd1',path='/org/freedesktop/systemd1/unit/wluma_2eservice'",
      "monitor"]
    stdout: SplitParser {
      onRead: function(line) { if (line.indexOf("PropertiesChanged") !== -1) recheck.restart() }
    }
    onExited: restartWatch.start()
  }

  Timer { id: restartWatch; interval: 5000; onTriggered: watch.running = true }
  Timer { interval: 60000; running: true; repeat: true; onTriggered: probe.running = true }
  // Debounces the activating/deactivating bursts a start or stop emits.
  Timer { id: recheck; interval: 300; onTriggered: probe.running = true }

  onPressed: function() { root.toggle() }
}
