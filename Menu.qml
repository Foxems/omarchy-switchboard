import QtQuick
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui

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
      anchors.centerIn: parent
      width: Math.min(implicitWidth, parent.width - 24)
      height: Math.min(implicitHeight, parent.height - 24)
      library: root.shell ? root.shell.appLibrary : null
      dock: root.service
      onDismiss: root.shell.hide(root.shell.pluginId)
    }
  }
}
