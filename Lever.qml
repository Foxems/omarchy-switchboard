import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The shell's own switch, reachable by keyboard.
ToggleSwitch {
  required property string label
  Layout.rightMargin: -cursorPad
  trackHeight: Style.space(18)
  foreground: Commons.Color.menu.text
  activeFocusOnTab: true
  hasCursor: activeFocus
  Accessible.role: Accessible.CheckBox
  Accessible.name: label
  Accessible.checked: checked
  Accessible.onPressAction: toggled()
  Keys.onSpacePressed: event => { if (!event.isAutoRepeat) toggled() }
  Keys.onReturnPressed: event => { if (!event.isAutoRepeat) toggled() }
  Keys.onEnterPressed: event => { if (!event.isAutoRepeat) toggled() }
}
