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
  // Fading out, with the keyboard already back at the window underneath.
  property bool leaving: false

  function open(payloadJson) {
    leaving = false
    opened = true
    board.focusSearch()
  }

  function close() {
    tasks.active = false
    leaving = false
    opened = false
  }

  function returnToApps() {
    tasks.active = false
    board.focusSearch()
  }

  function dismiss() { shell.hide(shell.pluginId) }

  Timer {
    interval: Style.duration(90)
    running: root.leaving
    onTriggered: root.dismiss()
  }

  LauncherWindow {
    id: overlay
    shown: root.opened
    shownKeyboardFocus: root.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    readonly property bool arrived: contentRevealed && !root.leaving
    WlrLayershell.namespace: "omarchy-dock-apps"

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
      opacity: overlay.arrived ? board.options?.dim ?? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(root.leaving ? 90 : 140); easing.type: Easing.OutCubic } }
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.leaving = true
      }
    }

    // Rises into place over the scrim. Typing works from the first frame.
    Item {
      id: stage
      anchors.fill: parent
      opacity: overlay.arrived ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(root.leaving ? 90 : 140); easing.type: Easing.OutCubic } }
      transform: Translate {
        y: overlay.arrived ? 0 : Style.space(root.leaving ? 6 : 14)
        Behavior on y { NumberAnimation { duration: Style.duration(root.leaving ? 90 : 220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      }
      readonly property var reserved: overlay.targetMonitor?.lastIpcObject?.reserved || []
      readonly property Item front: tasks.active ? tasksFrame : board

      RectangularShadow {
        anchors.fill: stage.front
        radius: Style.cornerRadius
        blur: Style.space(48)
        offset.y: Style.space(12)
        color: Qt.rgba(0, 0, 0, 0.4)
      }
      Board {
        id: board
        visible: !tasks.active
        anchors.centerIn: parent
        width: Placement.fit(parent.width, implicitWidth, gap, stage.reserved[0], stage.reserved[2])
        height: Placement.fit(parent.height, implicitHeight, gap, stage.reserved[1], stage.reserved[3])
        library: root.shell ? root.shell.appLibrary : null
        dock: root.service
        onTasksRequested: filter => {
          tasks.initialFilter = filter
          tasks.active = true
          tasksArrive.play(0, Style.space(10))
        }
        onHasTasklineChanged: if (!hasTaskline && tasks.active) root.returnToApps()
        onDismiss: root.dismiss()
        onLeave: root.leaving = true
      }
      Rectangle {
        id: tasksFrame
        visible: tasks.active
        anchors.centerIn: parent
        width: Placement.fit(parent.width, Style.space(1060), board.gap, stage.reserved[0], stage.reserved[2])
        height: Placement.fit(parent.height, Style.space(646), board.gap, stage.reserved[1], stage.reserved[3])
        transform: tasksArrive.shift
        color: Commons.Color.popups.background
        radius: Style.cornerRadius
        border.width: Math.max(1, Style.space(2))
        border.color: Commons.Color.popups.border
        Arrive { id: tasksArrive; view: tasksFrame }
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
            item.dismiss.connect(root.dismiss)
            item.forceActiveFocus()
            if (initialFilter && typeof item.openSearch === "function") item.openSearch(initialFilter)
          }
          onStatusChanged: if (status === Loader.Error) Qt.callLater(root.returnToApps)
        }
      }
    }
  }
}
