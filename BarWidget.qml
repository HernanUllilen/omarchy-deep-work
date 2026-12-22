import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.hernanullilen.deep-work"

  property bool active: false
  property int remaining: 0
  property string statusText: "OFF"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function refreshStatus() {
    if (!statusProc.running) statusProc.running = true
  }

  Process {
    id: statusProc
    command: ["omarchy-deep-work", "status"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const data = JSON.parse(text)
          root.active = data.active === true
          root.remaining = Math.max(0, Number(data.remaining || 0))
          root.statusText = data.phase || (root.active ? "FOCUS" : "OFF")
        } catch (e) {
          root.active = false
          root.remaining = 0
          root.statusText = "SETUP"
        }
      }
    }
  }

  Process {
    id: startProc
    command: ["omarchy-deep-work", "start"]
    running: false
    onExited: root.refreshStatus()
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.refreshStatus()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.active
      ? "FOCUS " + Math.floor(root.remaining / 60).toString().padStart(2, "0") + ":" + (root.remaining % 60).toString().padStart(2, "0")
      : "DEEP WORK"
    tooltipText: root.active
      ? "Focus session active — automatic unlock at zero"
      : "Start a 90-minute focus session"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton && !root.active && !startProc.running)
        startProc.running = true
    }
  }
}