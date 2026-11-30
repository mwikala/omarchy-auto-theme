import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// An image cropped into a frame, fading in once decoded over a tinted
// placeholder, and rounded to match the shell's corners.
Item {
  id: root

  property string path: ""
  property color foreground: Commons.Color.foreground
  property real zoom: 1
  property real radius: Style.cornerRadius
  readonly property bool ready: image.status === Image.Ready

  layer.enabled: radius > 0
  layer.effect: MultiEffect {
    maskEnabled: true
    maskSource: mask
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1.0
  }

  Rectangle {
    id: mask
    anchors.fill: parent
    radius: root.radius
    visible: false
    layer.enabled: true
  }

  Rectangle {
    anchors.fill: parent
    color: Util.alpha(root.foreground, 0.08)
  }

  Item {
    anchors.fill: parent
    clip: true

    SizedImage {
      id: image
      anchors.fill: parent
      url: Util.fileUrl(root.path)
      crop: true
      scale: root.zoom
      opacity: root.ready ? 1 : 0

      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      Behavior on scale {
        NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
    }
  }
}
