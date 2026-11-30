import QtQuick
import qs.Commons
import qs.Commons as Commons

// Today, midnight to midnight: day bright, night dark, and now marked.
Item {
  id: root

  property string sunrise: ""
  property string sunset: ""
  property int now: 0
  property color foreground: Commons.Color.foreground
  readonly property int rise: minutes(sunrise)
  readonly property int set: minutes(sunset)
  readonly property bool ready: rise >= 0 && set >= 0 && rise !== set
  // A place far from the local timezone can see daylight run past midnight,
  // with sunset before sunrise on the clock.
  readonly property bool wraps: set < rise
  readonly property var days: wraps ? [[rise, 1440], [0, set]] : [[rise, set]]
  readonly property bool day: wraps ? now >= rise || now < set : now >= rise && now < set
  readonly property int trackHeight: Style.space(6)
  // Sky colours rather than theme ones: day has to read as the light part on
  // light and dark themes alike.
  readonly property color dayColor: "#ffb938"
  readonly property color nightColor: "#3b4266"

  function minutes(time) {
    var match = /^(\d\d):(\d\d)$/.exec(time)
    return match ? Number(match[1]) * 60 + Number(match[2]) : -1
  }

  function at(minute) {
    var fraction = minute / 1440
    return (LayoutMirroring.enabled ? 1 - fraction : fraction) * track.width
  }

  function length(total) {
    return Math.floor(total / 60) + "h " + (total % 60) + "m"
  }

  implicitHeight: marker.height
  visible: ready

  Item {
    id: track
    width: parent.width
    height: marker.height

    Rectangle {
      id: sky
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: root.trackHeight
      radius: height / 2
      color: root.nightColor
    }

    Repeater {
      model: root.days

      Span {
        anchors.verticalCenter: parent.verticalCenter
        height: root.trackHeight
        color: root.dayColor
      }
    }

    // A tick, not a knob: the strip is a clock, not something to drag.
    Rectangle {
      id: marker
      width: Style.space(2) + border.width * 2
      height: Style.space(14)
      radius: width / 2
      x: Math.max(0, Math.min(track.width - width, root.at(root.now) - width / 2))
      color: root.foreground
      border.width: Style.space(1)
      border.color: Commons.Color.popups.background
    }
  }

  HoverHandler { id: hover }

  Hint {
    visible: hover.hovered
    text: "Daylight " + root.length((root.set - root.rise + 1440) % 1440) + " · " + (root.day
      ? "sunset in " + root.length((root.set - root.now + 1440) % 1440)
      : "sunrise in " + root.length((root.rise - root.now + 1440) % 1440))
  }

  component Span: Rectangle {
    required property var modelData
    x: Math.min(root.at(modelData[0]), root.at(modelData[1]))
    width: Math.abs(root.at(modelData[1]) - root.at(modelData[0]))
    radius: height / 2
  }
}
