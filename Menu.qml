import QtQuick
import QtQuick.Effects
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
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

  function close() {
    tasks.active = false
    opened = false
  }

  function returnToApps() {
    tasks.active = false
    board.focusSearch()
  }

  LauncherWindow {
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

    RectangularShadow {
      anchors.fill: board
      visible: board.visible
      opacity: board.opacity
      radius: board.radius
      blur: Style.space(48)
      offset.y: Style.space(12)
      color: Qt.rgba(0, 0, 0, 0.4)
    }
    Board {
      id: board
      // Short enough to stay out of the way of typing, which works from the first frame.
      readonly property bool arrived: overlay.contentRevealed
      opacity: arrived ? 1 : 0
      scale: arrived ? 1 : 0.98
      Behavior on opacity { enabled: board.arrived; NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Behavior on scale { enabled: board.arrived; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      visible: !tasks.active
      readonly property var reserved: overlay.targetMonitor?.lastIpcObject?.reserved || []
      anchors.centerIn: parent
      width: Placement.fit(parent.width, implicitWidth, gap, reserved[0], reserved[2])
      height: Placement.fit(parent.height, implicitHeight, gap, reserved[1], reserved[3])
      library: root.shell ? root.shell.appLibrary : null
      dock: root.service
      onTasksRequested: filter => {
        tasks.initialFilter = filter
        tasks.active = true
      }
      onHasTasklineChanged: if (!hasTaskline && tasks.active) root.returnToApps()
      onDismiss: root.shell.hide(root.shell.pluginId)
    }
    Rectangle {
      visible: tasks.active
      anchors.centerIn: parent
      readonly property var inset: board.reserved
      width: Placement.fit(parent.width, Style.space(1060), board.gap, inset[0], inset[2])
      height: Placement.fit(parent.height, Style.space(646), board.gap, inset[1], inset[3])
      color: Commons.Color.popups.background
      radius: Style.cornerRadius
      border.width: Math.max(1, Style.space(2))
      border.color: Commons.Color.popups.border
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
      Loader {
        id: tasks
        property string initialFilter: ""
        anchors.fill: parent
        anchors.margins: Style.space(17)
        active: false
        focus: active
        source: active ? Qt.resolvedUrl("../foxems.taskline/Dashboard.qml") : ""
        onLoaded: {
          item.embedded = true
          item.returnToBoard.connect(root.returnToApps)
          item.dismiss.connect(board.dismiss)
          item.forceActiveFocus()
          if (initialFilter && typeof item.openSearch === "function") item.openSearch(initialFilter)
        }
        onStatusChanged: if (status === Loader.Error) Qt.callLater(root.returnToApps)
      }
    }
  }
}
