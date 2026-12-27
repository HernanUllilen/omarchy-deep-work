import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.hernanullilen.deep-work"

  property bool active: false
  property string phase: "OFF"
  property int remaining: 0
  readonly property int sessionDuration: (phase === "REST" ? restMinutes : focusMinutes) * 60
  property int focusMinutes: 90
  property int restMinutes: 15
  property bool autoCycle: true
  property var sites: []
  property string newDomain: ""
  property string saveMessage: ""
  property bool pendingStart: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function refreshStatus() {
    if (!statusProc.running)
      statusProc.running = true
  }

  function loadConfig() {
    if (!configProc.running)
      configProc.running = true
  }

  function saveConfig() {
    const payload = {
      focus_minutes: Math.max(1, Math.min(240, Number(focusMinutes) || 90)),
      rest_minutes: Math.max(1, Math.min(60, Number(restMinutes) || 15)),
      auto_cycle: autoCycle,
      sites: sites
    }
    saveProc.command = ["omarchy-deep-work", "save-config", JSON.stringify(payload)]
    saveMessage = "Guardando…"
    saveProc.running = true
  }

  function beginSession() {
    pendingStart = true
    saveConfig()
  }

  function toggleSite(index) {
    const copy = sites.slice()
    const item = Object.assign({}, copy[index])
    item.enabled = !item.enabled
    copy[index] = item
    sites = copy
  }

  function addSite() {
    const domain = newDomain.trim().toLowerCase().replace(/^https?:\/\//, "").split("/")[0]
    if (!domain || !/^(?:[a-z0-9-]+\.)+[a-z]{2,63}$/.test(domain))
      return
    for (let i = 0; i < sites.length; i++)
      if (sites[i].domain === domain) return
    sites = sites.concat([{domain: domain, enabled: true}])
    newDomain = ""
    saveConfig()
  }

  function removeSite(index) {
    const copy = sites.slice()
    copy.splice(index, 1)
    sites = copy
    saveConfig()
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
          root.phase = String(data.phase || "OFF")
          root.remaining = Math.max(0, Number(data.remaining || 0))
        } catch (error) {
          root.active = false
          root.phase = "OFF"
          root.remaining = 0
        }
      }
    }
  }

  Process {
    id: configProc
    command: ["omarchy-deep-work", "config"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const data = JSON.parse(text)
          root.focusMinutes = Number(data.focus_minutes || 90)
          root.restMinutes = Number(data.rest_minutes || 15)
          root.autoCycle = data.auto_cycle === true
          root.sites = data.sites || []
        } catch (error) {
          root.saveMessage = "No se pudo leer la configuración"
        }
      }
    }
  }

  Process {
    id: saveProc
    command: ["omarchy-deep-work", "save-config", "{}"]
    running: false
    onExited: function(exitCode) {
      root.saveMessage = exitCode === 0 ? "Configuración guardada" : "Error al guardar"
      if (root.pendingStart && exitCode === 0) {
        root.pendingStart = false
        startProc.running = true
      } else {
        root.loadConfig()
      }
    }
  }

  Process {
    id: startProc
    command: ["omarchy-deep-work", "start"]
    running: false
    onExited: root.refreshStatus()
  }

  Process {
    id: stopProc
    command: ["omarchy-deep-work", "stop"]
    running: false
    onExited: root.refreshStatus()
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    onTriggered: root.refreshStatus()
  }

  Component.onCompleted: root.loadConfig()

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.active
      ? root.phase + " " + Math.floor(root.remaining / 60).toString().padStart(2, "0") + ":" + (root.remaining % 60).toString().padStart(2, "0")
      : "DEEP WORK"
    tooltipText: "Abrir controles de Deep Work"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) {
        root.loadConfig()
        popup.visible = !popup.visible
      }
    }
  }

  PopupWindow {
    id: popup
    anchor.item: button
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Right
    implicitWidth: 390
    implicitHeight: 700
    visible: false
    grabFocus: true
    color: "transparent"

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: "#191b22"
      border.color: "#343944"
      border.width: 1

      Flickable {
        anchors.fill: parent
        anchors.margins: 18
        contentWidth: width
        contentHeight: panel.implicitHeight
        clip: true

        Column {
          id: panel
          width: parent.width
          spacing: 13

          Text {
            text: "OMARCHY DEEP WORK"
            color: "#f5f5f5"
            font.family: "monospace"; font.pixelSize: 16
            font.bold: true
          }

          Item {
            width: parent.width
            height: 206

            CircularProgress {
              anchors.centerIn: parent
              width: 188
              height: 188
              progress: root.active && root.sessionDuration > 0
                ? Math.max(0, Math.min(1, 1 - root.remaining / root.sessionDuration))
                : 0
              trackColor: "#343944"
              fillColor: root.phase === "REST" ? "#58b99a" : "#f08c24"
              strokeWidth: 9
            }

            Column {
              anchors.centerIn: parent
              spacing: 5
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.active ? (root.phase === "REST" ? "DESCANSO" : "FOCUS") : "DEEP WORK"
                color: root.phase === "REST" ? "#58b99a" : "#f08c24"
                font.family: "sans-serif"
                font.pixelSize: 12
                font.bold: true
                font.letterSpacing: 1.4
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.active
                  ? Math.floor(root.remaining / 60).toString().padStart(2, "0") + ":" + (root.remaining % 60).toString().padStart(2, "0")
                  : "--:--"
                color: "#ffffff"
                font.family: "sans-serif"
                font.pixelSize: 35
                font.bold: true
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.active ? "TIEMPO RESTANTE" : "SESIÓN INACTIVA"
                color: "#9298a5"
                font.family: "sans-serif"
                font.pixelSize: 9
                font.letterSpacing: 1
              }
            }
          }

          Row {
            width: parent.width
            spacing: 10
            Column {
              width: (parent.width - 10) / 2
              spacing: 5
              Text { text: "FOCUS (min)"; color: "#b8b8b8"; font.family: "monospace"; font.pixelSize: 11 }
              Rectangle {
                width: parent.width; height: 38; radius: 7
                color: "#1b1b1b"; border.color: "#494949"
                TextInput {
                  anchors.fill: parent; anchors.margins: 9
                  text: String(root.focusMinutes)
                  color: "#ffffff"; font.family: "monospace"; font.pixelSize: 15
                  validator: IntValidator { bottom: 1; top: 240 }
                  onTextEdited: root.focusMinutes = Number(text)
                }
              }
            }
            Column {
              width: (parent.width - 10) / 2
              spacing: 5
              Text { text: "DESCANSO (min)"; color: "#b8b8b8"; font.family: "monospace"; font.pixelSize: 11 }
              Rectangle {
                width: parent.width; height: 38; radius: 7
                color: "#1b1b1b"; border.color: "#494949"
                TextInput {
                  anchors.fill: parent; anchors.margins: 9
                  text: String(root.restMinutes)
                  color: "#ffffff"; font.family: "monospace"; font.pixelSize: 15
                  validator: IntValidator { bottom: 1; top: 60 }
                  onTextEdited: root.restMinutes = Number(text)
                }
              }
            }
          }

          Row {
            width: parent.width
            spacing: 10
            Text {
              width: parent.width - 62
              text: "Repetir ciclos automáticamente"
              color: "#e6e6e6"; font.family: "monospace"; font.pixelSize: 12
              anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle {
              width: 48; height: 26; radius: 13
              color: root.autoCycle ? "#16a36a" : "#555b66"
              Rectangle {
                width: 20; height: 20; radius: 4; y: 3
                x: root.autoCycle ? 25 : 3
                color: "white"
              }
              MouseArea { anchors.fill: parent; onClicked: root.autoCycle = !root.autoCycle }
            }
          }

          Rectangle { width: parent.width; height: 1; color: "#3a3a3a" }

          Rectangle {
            id: sitesButton
            width: parent.width
            height: 54
            radius: 8
            color: sitesMouse.containsMouse ? "#292d36" : "#222630"
            border.color: "#3a414d"
            Row {
              anchors.fill: parent
              anchors.leftMargin: 13
              anchors.rightMargin: 13
              spacing: 8
              Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                  text: "PÁGINAS BLOQUEADAS"
                  color: "#f5f5f5"
                  font.family: "monospace"
                  font.pixelSize: 12
                  font.bold: true
                }
                Text {
                  text: root.sites.length + " dominios configurados"
                  color: "#9298a5"
                  font.family: "monospace"
                  font.pixelSize: 10
                }
              }
              Item { width: 1; height: 1 }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "›"
                color: "#f08c24"
                font.pixelSize: 25
              }
            }
            MouseArea {
              id: sitesMouse
              anchors.fill: parent
              hoverEnabled: true
              onClicked: {
                root.loadConfig()
                sitesPopup.visible = true
              }
            }
          }

          Text {
            text: root.saveMessage
            color: "#f08c24"; font.family: "monospace"; font.pixelSize: 10
            width: parent.width
          }

          Row {
            width: parent.width
            spacing: 8
            Rectangle {
              width: (parent.width - 8) / 2; height: 40; radius: 8
              color: root.active ? "#9b3c45" : "#17834f"
              Text {
                anchors.centerIn: parent
                text: root.active ? "Terminar" : "Iniciar Focus"
                color: "white"; font.family: "monospace"; font.pixelSize: 12; font.bold: true
              }
              MouseArea {
                anchors.fill: parent
                onClicked: {
                  if (root.active) stopProc.running = true
                  else root.beginSession()
                }
              }
            }
            Rectangle {
              width: (parent.width - 8) / 2; height: 40; radius: 8
              color: "#292929"
              Text { anchors.centerIn: parent; text: "Guardar ajustes"; color: "white"; font.family: "monospace"; font.pixelSize: 11 }
              MouseArea { anchors.fill: parent; onClicked: root.saveConfig() }
            }
          }

          Text {
            text: root.saveMessage
            color: "#f08c24"; font.family: "monospace"; font.pixelSize: 10
            width: parent.width
          }
        }
      }
    }
  }
  
  PopupWindow {
    id: sitesPopup
    anchor.item: sitesButton
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Right
    implicitWidth: 390
    implicitHeight: 610
    visible: false
    grabFocus: true
    color: "transparent"

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: "#191b22"
      border.color: "#343944"
      border.width: 1

      Column {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        Row {
          width: parent.width
          spacing: 8
          Text {
            text: "PÁGINAS BLOQUEADAS"
            color: "#f5f5f5"
            font.family: "monospace"
            font.pixelSize: 15
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
          }
          Item { width: 1; height: 1 }
          Text {
            text: "×"
            color: "#b8b8b8"
            font.pixelSize: 22
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: sitesPopup.visible = false }
          }
        }

        Text {
          text: "Administra los sitios que se bloquearán durante Focus."
          color: "#9298a5"
          font.family: "monospace"
          font.pixelSize: 10
          width: parent.width
          wrapMode: Text.WordWrap
        }

        Rectangle { width: parent.width; height: 1; color: "#3a3a3a" }

        Flickable {
          id: sitesFlick
          width: parent.width
          height: parent.height - 155
          contentWidth: width
          contentHeight: sitesColumn.implicitHeight
          clip: true

          Column {
            id: sitesColumn
            width: parent.width
            spacing: 7

            Repeater {
              model: root.sites
              delegate: Row {
                required property var modelData
                required property int index
                width: sitesColumn.width
                height: 34
                spacing: 8

                Text {
                  width: parent.width - 104
                  text: modelData.domain
                  color: "#e6e6e6"
                  font.family: "monospace"
                  font.pixelSize: 12
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                }

                Rectangle {
                  width: 44
                  height: 24
                  radius: 12
                  color: modelData.enabled ? "#16a36a" : "#555b66"
                  anchors.verticalCenter: parent.verticalCenter
                  Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    y: 3
                    x: modelData.enabled ? 23 : 3
                    color: "white"
                  }
                  MouseArea { anchors.fill: parent; onClicked: root.toggleSite(index) }
                }

                Text {
                  text: "×"
                  color: "#b8b8b8"
                  font.family: "monospace"
                  font.pixelSize: 18
                  width: 20
                  horizontalAlignment: Text.AlignHCenter
                  anchors.verticalCenter: parent.verticalCenter
                  MouseArea { anchors.fill: parent; onClicked: root.removeSite(index) }
                }
              }
            }

            Text {
              visible: root.sites.length === 0
              text: "No hay dominios configurados."
              color: "#9298a5"
              font.family: "monospace"
              font.pixelSize: 11
              padding: 10
            }
          }
        }

        Row {
          width: parent.width
          spacing: 7
          Rectangle {
            width: parent.width - 76
            height: 36
            radius: 7
            color: "#1b1b1b"
            border.color: "#494949"
            TextInput {
              anchors.fill: parent
              anchors.margins: 9
              text: root.newDomain
              onTextEdited: root.newDomain = text
              color: "#ffffff"
              font.family: "monospace"
              font.pixelSize: 12
              onAccepted: root.addSite()
            }
          }
          Rectangle {
            width: 69
            height: 36
            radius: 7
            color: "#f08c24"
            Text {
              anchors.centerIn: parent
              text: "Añadir"
              color: "white"
              font.family: "monospace"
              font.pixelSize: 11
              font.bold: true
            }
            MouseArea { anchors.fill: parent; onClicked: root.addSite() }
          }
        }

        Text {
          text: "Los cambios se guardan en tu configuración personal."
          color: "#858585"
          font.family: "monospace"
          font.pixelSize: 10
          width: parent.width
          wrapMode: Text.WordWrap
        }

        Row {
          width: parent.width
          spacing: 8
          Rectangle {
            width: (parent.width - 8) / 2
            height: 40
            radius: 8
            color: "#292929"
            Text {
              anchors.centerIn: parent
              text: "Cerrar"
              color: "white"
              font.family: "monospace"
              font.pixelSize: 11
            }
            MouseArea { anchors.fill: parent; onClicked: sitesPopup.visible = false }
          }
          Rectangle {
            width: (parent.width - 8) / 2
            height: 40
            radius: 8
            color: "#17834f"
            Text {
              anchors.centerIn: parent
              text: "Guardar ajustes"
              color: "white"
              font.family: "monospace"
              font.pixelSize: 11
            }
            MouseArea {
              anchors.fill: parent
              onClicked: {
                root.saveConfig()
                sitesPopup.visible = false
              }
            }
          }
        }
      }
    }
  }

}
