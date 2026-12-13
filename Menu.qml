import QtQuick
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui
import "Placement.js" as Placement

Item {
  id: root
  property var shell
  property var service
  property bool opened: false
  property var origin: null

  function open(payloadJson) {
    try {
      origin = JSON.parse(payloadJson || "{}")
    } catch (error) {
      origin = null
    }
    opened = true
    board.focusSearch()
  }

  function close() { opened = false }

  OverlayWindow {
    id: overlay
    shown: root.opened
    WlrLayershell.namespace: "omarchy-dock-apps"

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: board.dismiss()
      }
    }

    Board {
      id: board
      readonly property var bounds: Placement.place(parent.width, parent.height,
        implicitWidth, implicitHeight, gap, overlay.screen?.name,
        overlay.targetMonitor?.lastIpcObject?.reserved, root.origin)
      x: bounds.x
      y: bounds.y
      width: bounds.width
      height: bounds.height
      library: root.shell ? root.shell.appLibrary : null
      dock: root.service
      onDismiss: root.shell.hide(root.shell.pluginId)
    }
  }
}
