import QtQuick
import QtQuick.Layouts
import qs.Commons
import "Currency.js" as Currency

ColumnLayout {
  id: page
  required property var strings
  required property var store
  required property string version
  signal done()
  property bool choosingCurrency: false
  spacing: Style.space(12)

  function back() {
    if (choosingCurrency) {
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
      text: page.version
      opacity: 0.65
    }
    Action {
      label: page.strings.t("back")
      focus: true
      onTriggered: page.back()
    }
  }

  component Choice: RowLayout {
    id: choice
    required property string setting
    required property var values
    required property var labels
    Layout.fillWidth: true
    Label {
      Layout.fillWidth: true
      text: page.strings.t(choice.setting)
    }
    Repeater {
      model: choice.values
      Action {
        required property var modelData
        required property int index
        filled: true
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
      spacing: Style.space(12)
      RowLayout {
        Layout.fillWidth: true
        Label { Layout.fillWidth: true; text: page.strings.t("defaultCurrency") }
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
      Choice {
        setting: "links"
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
      opacity: 0.75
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
