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
  signal restartRequested()
  property string installed: ""
  property bool readFailed: false
  property bool confirmingRestart: false
  readonly property bool mismatch: !!installed && !!version && installed !== version
  property bool choosingCurrency: false
  spacing: Style.space(12)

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
      choosingCurrency = false
      currencyButton.forceActiveFocus()
    } else done()
  }
  Keys.onEscapePressed: back()
  RowLayout {
    Layout.fillWidth: true
    Label {
      Layout.fillWidth: true
      font.pixelSize: Style.font.heading
      font.bold: true
      text: page.choosingCurrency ? page.strings.t("defaultCurrency") : "Switchboard"
    }
    Label {
      visible: !page.choosingCurrency
      text: page.strings.t("runningVersion").arg(page.version)
      quiet: true
    }
    Action {
      label: page.strings.t("back")
      focus: true
      onTriggered: page.back()
    }
  }
  RowLayout {
    Layout.fillWidth: true
    visible: !page.choosingCurrency
    Label {
      Layout.fillWidth: true
      text: page.readFailed ? page.strings.t("versionError") : !page.installed ? ""
        : page.strings.t(page.mismatch ? "restartNeeded" : "installedVersion").arg(page.installed)
      wrapMode: Text.Wrap
    }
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

  // A setting on its own card.
  component Card: Rectangle {
    id: card
    default property alias content: line.data
    property string caption
    Layout.fillWidth: true
    implicitHeight: Style.space(50)
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.menu.text, 0.04)
    RowLayout {
      id: line
      anchors.fill: parent
      anchors.leftMargin: Style.space(14)
      anchors.rightMargin: Style.space(8)
      spacing: Style.space(4)
      Label { Layout.fillWidth: true; text: card.caption }
    }
  }
  component Choice: Card {
    id: choice
    required property string setting
    required property var values
    required property var labels
    caption: page.strings.t(setting)
    Repeater {
      model: choice.values
      Action {
        required property var modelData
        required property int index
        label: choice.labels[index]
        selected: page.store.values[choice.setting] === modelData
        onTriggered: page.store.change(choice.setting, modelData)
      }
    }
  }

  Flickable {
    Layout.fillWidth: true
    Layout.fillHeight: true
    contentHeight: page.choosingCurrency ? currencies.implicitHeight : choices.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    enabled: page.store.ready
    ColumnLayout {
      id: choices
      width: parent.width
      visible: !page.choosingCurrency
      spacing: Style.space(6)
      Card {
        caption: page.strings.t("defaultCurrency")
        Action {
          id: currencyButton
          label: page.store.values.currency
          glyph: ""
          filled: true
          onTriggered: page.choosingCurrency = true
        }
      }
      Choice {
        setting: "columns"
        values: [4, 5, 6]
        labels: values.map(n => I18n.formatNumber(n))
      }
      Choice {
        setting: "dim"
        values: [0, 0.5, 1]
        labels: [page.strings.t("off"), page.strings.t("soft"), page.strings.t("themeDim")]
      }
      Choice {
        setting: "indicators"
        values: [false, true]
        labels: [page.strings.t("off"), page.strings.t("on")]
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
