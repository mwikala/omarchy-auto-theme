import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Catalog.js" as Catalog

// One half of the light/dark pair: what that slot will look like, and the way
// into browsing it.
Rectangle {
  id: root

  property string slot: "light"
  property string theme: ""
  property string background: ""
  property string image: ""
  property bool current: false
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property bool hot: hover.hovered || activeFocus
  readonly property int pad: Style.spacing.sm

  signal activated()

  function mix(from, to, amount) {
    return Qt.rgba(from.r + (to.r - from.r) * amount, from.g + (to.g - from.g) * amount,
      from.b + (to.b - from.b) * amount, 1)
  }

  implicitHeight: pad + thumb.height + Style.spacing.sm + name.implicitHeight + pad
  radius: Style.cornerRadius
  color: mix(Commons.Color.popups.background, foreground, hot ? 0.10 : 0.05)
  border.width: activeFocus ? Style.focusBorderWidth : 0
  border.color: Util.alpha(foreground, 0.5)
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: (slot === "light" ? "Light" : "Dark") + " theme: " + theme
  Accessible.description: background ? "Background: " + Catalog.backgroundLabel(background) : ""

  Behavior on color { ColorAnimation { duration: Style.duration(120) } }

  Keys.onReturnPressed: activated()
  Keys.onEnterPressed: activated()
  Keys.onSpacePressed: activated()

  HoverHandler {
    id: hover
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler { onTapped: root.activated() }

  Thumb {
    id: thumb
    x: root.pad
    y: root.pad
    width: root.width - root.pad * 2
    height: Math.round(width * 9 / 16)
    path: root.image
    foreground: root.foreground
    zoom: root.hot ? 1.04 : 1
  }

  Rectangle {
    visible: root.current
    anchors.top: thumb.top
    anchors.left: thumb.left
    anchors.margins: Style.spacing.xs
    width: now.implicitWidth + Style.spacing.sm * 2
    height: now.implicitHeight + Style.spacing.xxs * 2
    radius: Style.cornerRadius
    color: Commons.Color.accent

    Text {
      id: now
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: "Now"
      color: Commons.Color.popups.background
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.weight: Font.DemiBold
    }
  }

  Row {
    id: name
    anchors.top: thumb.bottom
    anchors.topMargin: Style.spacing.sm
    anchors.left: thumb.left
    width: thumb.width
    spacing: Style.spacing.sm

    Text {
      id: glyph
      textFormat: Text.PlainText
      text: Catalog.modeGlyph(root.slot)
      color: root.current ? root.foreground : root.dim
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
    }

    Text {
      width: parent.width - glyph.width - parent.spacing
      textFormat: Text.PlainText
      text: root.theme
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      font.weight: Font.Medium
      elide: Text.ElideRight
    }
  }
}
