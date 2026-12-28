import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Currency.js" as Currency

ColumnLayout {
  id: page
  required property var strings
  required property var store
  required property string version
  signal done()
  signal closed()
  signal restartRequested()
  property string installed: ""
  property bool readFailed: false
  property bool confirmingRestart: false
  readonly property bool mismatch: !!installed && !!version && installed !== version
  property bool choosingCurrency: false
  spacing: Style.space(10)

  FileView {
    path: decodeURIComponent(Qt.resolvedUrl("manifest.json").toString().slice(7))
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoadFailed: page.readFailed = true
    onLoaded: {
      try {
        const manifest = JSON.parse(text())
        if (manifest.id !== "foxems.switchboard" || typeof manifest.version !== "string" || !manifest.version)
          throw new Error("Invalid manifest")
        page.installed = manifest.version
        page.readFailed = false
      } catch (error) {
        page.readFailed = true
      }
      page.confirmingRestart = false
    }
  }

  function back() {
    if (confirmingRestart) confirmingRestart = false
    else if (choosingCurrency) {
      turn(false)
      currencyButton.forceActiveFocus()
    } else done()
  }
  function turn(deeper) {
    choosingCurrency = deeper
    scroll.contentY = 0
    arrive.play(Style.space(deeper ? 20 : -20), 0)
  }
  Arrive { id: arrive; view: scroll; faintest: 0.3 }

  Keys.onEscapePressed: back()
  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(8)
    Action {
      focus: true
      compact: true
      label: page.strings.t("back")
      glyph: Commons.I18n.rightToLeft ? "\u{F0054}" : "\u{F004D}"
      lean: Commons.I18n.rightToLeft ? 3 : -3
      onTriggered: page.back()
    }
    Label {
      Layout.fillWidth: true
      font.pixelSize: Style.font.heading
      font.bold: true
      text: page.strings.t(page.choosingCurrency ? "defaultCurrency" : "preferences")
    }
    Label {
      visible: !page.choosingCurrency
      font.pixelSize: Style.font.bodySmall
      quiet: true
      text: page.strings.t("runningVersion").arg(page.version)
    }
    Action {
      compact: true
      label: page.strings.t("close")
      glyph: "\u{F0156}"
      onTriggered: page.closed()
    }
  }
  Rectangle {
    Layout.fillWidth: true
    implicitHeight: 1
    color: Util.alpha(Commons.Color.menu.text, 0.12)
  }

  // A setting's name with its control at the end of the row.
  component Setting: RowLayout {
    id: setting
    required property string caption
    default property alias control: slot.data
    Layout.fillWidth: true
    Layout.preferredHeight: Style.space(42)
    spacing: Style.space(12)
    Label { Layout.fillWidth: true; font.pixelSize: Style.font.body; text: setting.caption }
    RowLayout { id: slot; spacing: Style.space(4) }
  }
  component Choice: Setting {
    id: choice
    required property string key
    required property var values
    property alias labels: options.labels
    caption: page.strings.t(key)
    Segments {
      id: options
      current: choice.values.indexOf(page.store.values[choice.key])
      onPicked: index => page.store.change(choice.key, choice.values[index])
    }
  }

  Flickable {
    id: scroll
    Layout.fillWidth: true
    Layout.fillHeight: true
    contentHeight: page.choosingCurrency ? currencies.implicitHeight : choices.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    enabled: page.store.ready
    transform: arrive.shift
    ColumnLayout {
      id: choices
      width: parent.width
      visible: !page.choosingCurrency
      spacing: 0
      Heading { Layout.fillWidth: true; text: page.strings.t("look") }
      Choice {
        key: "columns"
        values: [4, 5, 6]
        labels: values.map(n => Commons.I18n.formatNumber(n))
      }
      Choice {
        key: "dim"
        values: [0, 0.5, 1]
        labels: [page.strings.t("off"), page.strings.t("soft"), page.strings.t("themeDim")]
      }
      Setting {
        caption: page.strings.t("indicators")
        Lever {
          label: parent.parent.caption
          checked: page.store.values.indicators
          onToggled: page.store.change("indicators", !checked)
        }
      }
      Heading { Layout.fillWidth: true; Layout.topMargin: Style.space(8); text: page.strings.t("currency") }
      Setting {
        caption: page.strings.t("defaultCurrency")
        Action {
          id: currencyButton
          implicitHeight: Style.space(30)
          label: page.store.values.currency
          glyph: "\uF0AC"
          filled: true
          onTriggered: page.turn(true)
        }
      }
      Heading { Layout.fillWidth: true; Layout.topMargin: Style.space(8); text: page.strings.t("version") }
      Setting {
        caption: page.readFailed ? page.strings.t("versionError") : !page.installed ? ""
          : page.mismatch ? page.strings.t("restartNeeded").arg(page.installed) : page.strings.t("installedVersion").arg(page.installed)
        Action {
          visible: page.mismatch && !page.readFailed && !page.confirmingRestart
          label: page.strings.t("restartShell")
          filled: true
          onTriggered: {
            page.confirmingRestart = true
            cancelRestart.forceActiveFocus()
          }
        }
        Action {
          id: cancelRestart
          visible: page.confirmingRestart
          label: page.strings.t("cancel")
          onTriggered: page.back()
        }
        Action {
          visible: page.confirmingRestart && page.mismatch && !page.readFailed
          label: page.strings.t("confirmRestart")
          filled: true
          onTriggered: page.restartRequested()
        }
      }
    }
    GridLayout {
      id: currencies
      visible: page.choosingCurrency
      width: parent.width
      columns: Math.max(1, Math.min(6, Math.floor(width / Style.space(72))))
      Repeater {
        model: page.choosingCurrency ? Currency.codes : []
        Action {
          required property string modelData
          Layout.fillWidth: true
          filled: true
          selected: page.store.values.currency === modelData
          label: modelData
          onTriggered: {
            page.store.change("currency", modelData)
            page.back()
          }
        }
      }
    }
  }
  RowLayout {
    Layout.fillWidth: true
    Label {
      Layout.fillWidth: true
      quiet: true
      font.pixelSize: Style.font.bodySmall
      text: page.strings.t(page.store.failed ? "settingsError" : "autoSave")
      wrapMode: Text.Wrap
    }
    Action {
      visible: !page.choosingCurrency
      enabled: page.store.ready
      label: page.strings.t("defaults")
      onTriggered: page.store.save({})
    }
  }
}
