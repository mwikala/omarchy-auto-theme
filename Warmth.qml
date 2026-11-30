import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Kelvin.js" as Kelvin

Item {
  id: root

  property int temperature: 4000
  property int standard: 4000
  property color foreground: Commons.Color.foreground
  property bool active: false
  readonly property bool dragging: pointer.pressed
  property int preview: temperature
  property bool restoring: false

  signal moved(int temperature)
  signal committed(int temperature)
  signal cancelled()

  implicitHeight: Style.spacing.controlHeight
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  Accessible.name: "Night light warmth"
  Accessible.description: Kelvin.name(preview) + ", " + preview + " Kelvin. Right is warmer. Delete restores " + standard + " Kelvin."

  onTemperatureChanged: if (!dragging) preview = temperature

  function adjust(kelvin) {
    preview = Math.max(2500, Math.min(5500, Math.round(kelvin / 100) * 100))
  }

  function restore() {
    adjust(standard)
    committed(preview)
  }

  function point(position) {
    adjust(5500 - Math.max(0, Math.min(1, position / width)) * 3000)
    moved(preview)
  }

  Keys.onPressed: function(event) {
    if (event.key === Qt.Key_Right || event.key === Qt.Key_Left) {
      adjust(preview + (event.key === Qt.Key_Right ? -100 : 100))
      committed(preview)
      event.accepted = true
    } else if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
      adjust(event.key === Qt.Key_Home ? 5500 : 2500)
      committed(preview)
      event.accepted = true
    } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
      restore()
      event.accepted = true
    }
  }

  // The track is the range itself, neutral to candlelight, so its colour
  // says what the slider does.
  Rectangle {
    id: track
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: Style.space(6)
    radius: height / 2
    opacity: root.active || root.dragging || hover.hovered ? 1 : 0.75
    border.width: Style.space(1)
    border.color: Util.alpha(root.foreground, 0.18)
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Kelvin.color(5500) }
      GradientStop { position: 0.5; color: Kelvin.color(4000) }
      GradientStop { position: 1; color: Kelvin.color(2500) }
    }

    Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }
  }

  Rectangle {
    id: knob
    width: Style.space(16)
    height: width
    radius: width / 2
    x: Math.max(0, Math.min(root.width - width, root.width * (5500 - root.preview) / 3000 - width / 2))
    anchors.verticalCenter: track.verticalCenter
    color: Kelvin.color(root.preview)
    border.width: root.activeFocus ? Style.space(2) : Style.space(1)
    border.color: root.activeFocus ? Commons.Color.accent : Util.alpha(root.foreground, 0.7)
    scale: root.dragging ? 1.2 : hover.hovered ? 1.1 : 1

    Behavior on scale {
      NumberAnimation { duration: Style.duration(140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
  }

  HoverHandler { id: hover }

  // A click lands only once it can't be the start of a double-click, so a
  // reset never flashes the clicked warmth on screen first.
  Timer {
    id: settle
    interval: Qt.styleHints.mouseDoubleClickInterval
    onTriggered: root.committed(root.preview)
  }

  MouseArea {
    id: pointer
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

    property real pressX: 0
    property bool dragged: false

    onPressed: function(mouse) {
      root.forceActiveFocus()
      if (mouse.button === Qt.MiddleButton) { settle.stop(); root.restore(); return }
      pressX = mouse.x
      dragged = false
    }
    onPositionChanged: function(mouse) {
      if (!(pressedButtons & Qt.LeftButton) || root.restoring) return
      if (!dragged && Math.abs(mouse.x - pressX) < Style.space(3)) return
      dragged = true
      settle.stop()
      root.point(mouse.x)
    }
    onDoubleClicked: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      settle.stop()
      root.restoring = true
      root.adjust(root.standard)
    }
    onReleased: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      if (root.restoring) { root.restoring = false; root.committed(root.preview); return }
      if (dragged) { root.committed(root.preview); return }
      root.adjust(5500 - Math.max(0, Math.min(1, mouse.x / root.width)) * 3000)
      settle.restart()
    }
    onCanceled: { settle.stop(); root.restoring = false; root.preview = root.temperature; root.cancelled() }
    onWheel: function(wheel) {
      root.adjust(root.preview + (wheel.angleDelta.y > 0 ? -100 : 100))
      root.committed(root.preview)
    }
  }
}
