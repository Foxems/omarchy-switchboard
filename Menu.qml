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

  function open(payloadJson) {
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
      opacity: board.options?.dim ?? 1
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: board.dismiss()
      }
    }

    Board {
      id: board
      readonly property var reserved: overlay.targetMonitor?.lastIpcObject?.reserved || []
      anchors.centerIn: parent
      width: Placement.fit(parent.width, implicitWidth, gap, reserved[0], reserved[2])
      height: Placement.fit(parent.height, implicitHeight, gap, reserved[1], reserved[3])
      library: root.shell ? root.shell.appLibrary : null
      dock: root.service
      onDismiss: root.shell.hide(root.shell.pluginId)
    }
  }
}
