import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A radio group drawn as one control. The selection slides between options
// so a change reads as movement, not a repaint. One Tab stop: arrows move the
// cursor and Enter or Space chooses, so passing over an option never applies it.
BorderSurface {
  id: root

  // [{ value, label, icon }]
  property var options: []
  property string value: ""
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property string caption: ""
  property int cursor: -1
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property int selectedIndex: {
    for (var index = 0; index < options.length; index++)
      if (options[index].value === value) return index
    return -1
  }

  signal selected(string value)

  function choose(index) {
    if (index < 0 || index >= options.length) return
    cursor = index
    selected(options[index].value)
  }

  implicitHeight: Style.spacing.controlHeight + Style.spacing.xs * 2
  radius: Style.cornerRadius
  color: Style.normalFillFor(foreground, Commons.Color.accent)
  activeFocusOnTab: true
  Accessible.role: Accessible.Grouping
  Accessible.name: caption

  onActiveFocusChanged: cursor = activeFocus ? Math.max(0, selectedIndex) : -1

  Keys.onPressed: function(event) {
    var key = Util.readingKey(event)
    if (key === Qt.Key_Left) cursor = Math.max(0, cursor - 1)
    else if (key === Qt.Key_Right) cursor = Math.min(options.length - 1, cursor + 1)
    else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].indexOf(event.key) !== -1) choose(cursor)
    else return
    event.accepted = true
  }

  Item {
    id: inner
    anchors.fill: parent
    anchors.margins: Style.spacing.xs

    readonly property real segment: (width - row.spacing * Math.max(0, root.options.length - 1)) / Math.max(1, root.options.length)

    Rectangle {
      id: pill
      readonly property Item target: segments.count > root.selectedIndex && root.selectedIndex >= 0
        ? segments.itemAt(root.selectedIndex) : null
      // Placed without motion first, so opening the panel doesn't slide it in.
      property bool settled: false
      onTargetChanged: if (target && !settled) Qt.callLater(function() { pill.settled = true })
      visible: target !== null
      x: target ? target.x : 0
      width: inner.segment
      height: inner.height
      radius: Math.max(0, Style.cornerRadius - Style.spacing.xs)
      color: Util.alpha(root.foreground, Style.selectedFillAlpha)

      Behavior on x {
        enabled: pill.settled
        NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
    }

    Row {
      id: row
      anchors.fill: parent
      spacing: Style.spacing.xs

      Repeater {
        id: segments
        model: root.options

        Item {
          id: option

          required property var modelData
          required property int index
          readonly property bool chosen: index === root.selectedIndex
          readonly property bool cursor: root.activeFocus && index === root.cursor
          readonly property bool lit: chosen || hover.hovered || cursor

          width: inner.segment
          height: row.height
          Accessible.role: Accessible.RadioButton
          Accessible.name: root.caption + ": " + modelData.label
          Accessible.checkable: true
          Accessible.checked: chosen

          HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
          }

          TapHandler { onTapped: root.choose(option.index) }

          Rectangle {
            anchors.fill: parent
            radius: pill.radius
            color: Util.alpha(root.foreground, Style.hoverFillAlpha)
            border.width: option.cursor ? Style.focusBorderWidth : 0
            border.color: Util.alpha(root.foreground, 0.6)
            opacity: option.cursor || (hover.hovered && !option.chosen) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          }

          Row {
            anchors.centerIn: parent
            spacing: Style.spacing.sm

            Text {
              visible: text !== ""
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: option.modelData.icon || ""
              color: option.lit ? root.foreground : root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              Behavior on color { ColorAnimation { duration: Style.duration(140) } }
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: option.modelData.label
              color: option.lit ? root.foreground : root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              font.weight: option.chosen ? Font.DemiBold : Font.Normal
              Behavior on color { ColorAnimation { duration: Style.duration(140) } }
            }
          }
        }
      }
    }
  }
}
