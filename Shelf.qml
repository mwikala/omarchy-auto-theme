import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A sideways strip of thumbnails that snaps to whole tiles. Arrows move the
// cursor, Enter or a click chooses, and the vertical wheel scrolls it.
FocusScope {
  id: root

  // [{ key, label, image, badge }]
  property var tiles: []
  property string value: ""
  property string caption: ""
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property real tileWidth: Style.space(140)
  readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property alias currentIndex: list.currentIndex
  readonly property alias contentX: list.contentX
  readonly property int selectedIndex: {
    for (var index = 0; index < tiles.length; index++)
      if (tiles[index].key === value) return index
    return -1
  }

  signal chosen(string key)

  // Lets the view find the spot (mirroring included), then glides there.
  function reveal(index, animated) {
    if (index < 0 || index >= list.count) return
    var from = list.contentX
    glide.stop()
    list.positionViewAtIndex(index, ListView.Contain)
    var to = list.contentX
    if (!animated || from === to) return
    list.contentX = from
    glide.to = to
    glide.start()
  }

  function choose(index) {
    if (index < 0 || index >= list.count) return
    list.currentIndex = index
    chosen(tiles[index].key)
  }

  function move(step) {
    list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + step))
  }

  implicitHeight: tileHeight + Style.spacing.sm + labelMetrics.height
  activeFocusOnTab: true
  Accessible.role: Accessible.List
  Accessible.name: caption

  onTilesChanged: Qt.callLater(function() {
    list.currentIndex = Math.max(0, root.selectedIndex)
    root.reveal(list.currentIndex, false)
  })
  onSelectedIndexChanged: if (selectedIndex >= 0 && !activeFocus) list.currentIndex = selectedIndex
  onWidthChanged: Qt.callLater(function() { root.reveal(list.currentIndex, false) })

  Keys.onPressed: function(event) {
    var key = Util.readingKey(event)
    if (key === Qt.Key_Left) move(-1)
    else if (key === Qt.Key_Right) move(1)
    else if (event.key === Qt.Key_Home) list.currentIndex = 0
    else if (event.key === Qt.Key_End) list.currentIndex = list.count - 1
    else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].indexOf(event.key) !== -1) choose(list.currentIndex)
    else return
    event.accepted = true
  }

  FontMetrics {
    id: labelMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  ListView {
    id: list
    anchors.fill: parent
    orientation: ListView.Horizontal
    spacing: Style.spacing.md
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    snapMode: ListView.SnapToItem
    highlightFollowsCurrentItem: false
    keyNavigationEnabled: false
    model: root.tiles
    onCurrentIndexChanged: root.reveal(currentIndex, true)

    NumberAnimation {
      id: glide
      target: list
      property: "contentX"
      duration: Style.duration(200)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }

    WheelHandler {
      acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
      onWheel: function(event) {
        var pixels = event.pixelDelta.x || event.pixelDelta.y
        var delta = pixels ? pixels * Style.touchpadScrollFactor
          : (event.angleDelta.x || event.angleDelta.y) / 120 * (root.tileWidth + list.spacing)
        glide.stop()
        list.contentX = Math.max(list.originX,
          Math.min(list.contentX - delta, list.originX + list.contentWidth - list.width))
      }
    }

    delegate: Item {
      id: tile

      required property var modelData
      required property int index
      readonly property bool selected: index === root.selectedIndex
      readonly property bool cursor: root.activeFocus && ListView.isCurrentItem

      width: root.tileWidth
      height: list.height
      Accessible.role: Accessible.ListItem
      Accessible.name: modelData.label
      Accessible.selected: selected

      HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
      }

      TapHandler { onTapped: root.choose(tile.index) }

      Thumb {
        id: thumb
        width: root.tileWidth
        height: root.tileHeight
        path: tile.modelData.image || ""
        foreground: root.foreground
        zoom: hover.hovered || tile.cursor ? 1.06 : 1
      }

      // Two strokes so the ring reads on light and dark images alike.
      Rectangle {
        anchors.fill: thumb
        radius: Style.cornerRadius
        color: "transparent"
        border.width: Style.space(2)
        border.color: tile.selected ? Commons.Color.accent : root.foreground
        opacity: tile.selected || tile.cursor ? 1 : hover.hovered ? 0.3 : 0

        Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }

        Rectangle {
          anchors.fill: parent
          anchors.margins: parent.border.width
          radius: Math.max(0, Style.cornerRadius - parent.border.width)
          color: "transparent"
          border.width: Style.space(1)
          border.color: Commons.Color.popups.background
          visible: tile.selected || tile.cursor
        }
      }

      Rectangle {
        visible: badge.text !== ""
        anchors.top: thumb.top
        anchors.right: thumb.right
        anchors.margins: Style.spacing.xs
        width: badge.implicitWidth + Style.spacing.sm * 2
        height: badge.implicitHeight + Style.spacing.xxs * 2
        radius: Style.cornerRadius
        color: Util.alpha(Commons.Color.popups.background, 0.85)

        Text {
          id: badge
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: tile.modelData.badge || ""
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Text {
        anchors.top: thumb.bottom
        anchors.topMargin: Style.spacing.sm
        width: root.tileWidth
        textFormat: Text.PlainText
        text: tile.modelData.label
        color: tile.selected || tile.cursor || hover.hovered ? root.foreground : root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.weight: tile.selected ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight

        Behavior on color { ColorAnimation { duration: Style.duration(120) } }
      }
    }
  }

  // Fades at either edge say there is more to scroll to.
  component Fade: Rectangle {
    property bool leading: false
    property bool shown: false
    width: Style.space(28)
    height: root.tileHeight
    opacity: shown ? 1 : 0
    visible: opacity > 0
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Util.alpha(Commons.Color.popups.background, leading ? 0.9 : 0) }
      GradientStop { position: 1; color: Util.alpha(Commons.Color.popups.background, leading ? 0 : 0.9) }
    }
    Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }
  }

  Fade {
    leading: true
    x: 0
    shown: !list.atXBeginning
  }

  Fade {
    x: root.width - width
    shown: !list.atXEnd
  }
}
