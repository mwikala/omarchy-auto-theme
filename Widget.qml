import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Catalog.js" as Catalog
import "Kelvin.js" as Kelvin

Panel {
  id: root
  moduleName: "mwikala.auto-theme"
  ipcTarget: "mwikala.auto-theme"

  // Panel's built-in handler only exposes open/close/toggle; the script also
  // needs refresh to push state after it applies a change.
  manageIpc: false

  // The shell's PATH has no ~/.local/bin, so resolve the engine inside the
  // plugin wherever it is installed.
  readonly property string script: decodeURIComponent(Qt.resolvedUrl("bin/omarchy-auto-theme")
    .toString()
    .replace(/^file:\/\//, ""))

  property string mode: ""
  property bool followSun: false
  property string nightlight: "off"
  property string nightlightState: "off"
  property int temperature: 4000
  property int shownTemperature: temperature
  property string lightTheme: ""
  property string darkTheme: ""
  property string lightBackground: ""
  property string darkBackground: ""
  property var lightBackgrounds: []
  property var darkBackgrounds: []
  property string nextChange: ""
  property string nextEvent: ""
  property string sunrise: ""
  property string sunset: ""
  property string issue: ""
  property string location: ""
  property string locationSource: "ip"
  property string place: ""
  property bool locationOpen: false
  property var themes: []
  property var catalog: []
  property string catalogText: ""
  property string browsing: ""
  // Outlives browsing, so the shelves keep their content while fading out.
  property string shelfSlot: "light"
  property var pending: []
  property string failure: ""
  property bool previewing: false
  property bool executing: false
  property bool refreshPending: false
  property int revision: 0
  readonly property bool busy: executing || pending.length > 0

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property string label: mode === "light" ? "󰖨" : mode === "dark" ? "󰖔" : "󰔎"
  readonly property string selection: followSun ? "auto" : mode
  readonly property bool nightlightActive: nightlight === "on" || (nightlight === "auto" && nightlightState === "on")

  property int minute: 0

  readonly property string whereText: {
    if (issue === "sunwait") return "Needs sunwait"
    if (issue === "location") return locateProc.running ? "󰍎 Locating…" : "󰍎 Set location"
    return "󰍎 " + (place || "Location")
  }

  function refresh() {
    if (busy || previewing) return
    if (stateProc.running) { refreshPending = true; return }
    refreshPending = false
    stateProc.revision = revision
    stateProc.running = true
  }

  function run(args) {
    revision++
    failure = ""
    // Coalesce drags and rapid mode changes, keeping the final save after any
    // preview already in flight. Arguments never pass through a shell string.
    pending = pending.filter(function(command) {
      if (command[0] === "preview-temperature") return false
      return command[0] !== args[0] || command[0] === "config"
    }).concat([args])
    drain()
  }

  function drain() {
    if (executing || pending.length === 0) return
    executing = true
    commandProc.command = [root.script].concat(pending[0])
    pending = pending.slice(1)
    commandProc.running = true
  }

  function selectMode(value) {
    followSun = value === "auto"
    if (value !== "auto") mode = value
    run(value === "auto" ? ["enable"] : ["mode", value])
  }

  function selectNightlight(value) {
    nightlight = value
    run(["nightlight", value])
  }

  function previewTemperature(value) {
    previewing = true
    shownTemperature = value
    run(["preview-temperature", String(value)])
  }

  function saveTemperature(value) {
    previewing = false
    shownTemperature = value
    run(["temperature", String(value)])
  }

  function cancelPreview() {
    if (!previewing) return
    previewing = false
    run(["temperature", String(temperature)])
  }

  function themeFor(slot) { return slot === "light" ? lightTheme : darkTheme }
  function backgroundFor(slot) { return slot === "light" ? lightBackground : darkBackground }
  function backgroundsFor(slot) { return slot === "light" ? lightBackgrounds : darkBackgrounds }

  function chooseTheme(slot, name) {
    if (!name || name === themeFor(slot)) return

    if (slot === "light") {
      lightTheme = name
      lightBackground = ""
    } else {
      darkTheme = name
      darkBackground = ""
    }

    run(["config", slot, name])
  }

  function chooseBackground(slot, name) {
    if (slot === "light") lightBackground = name
    else darkBackground = name
    run(["config", slot + "-bg", name])
  }

  function reloadCatalog() {
    if (themesProc.running) themesProc.pending = true
    else themesProc.running = true
  }

  function browse(slot) {
    shelfSlot = slot
    browsing = slot
    Qt.callLater(function() { themeShelf.forceActiveFocus() })
  }

  // Keyboard users land back on the card they came from.
  function back(pointer) {
    var slot = browsing
    browsing = ""
    if (pointer || !slot) keyCatcher.forceActiveFocus()
    else slots.itemAt(slot === "light" ? 0 : 1).forceActiveFocus()
  }

  ShellIpc {
    target: root.ipcTarget

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): void { root.refresh() }
  }

  Component.onCompleted: {
    refresh()
    reloadCatalog()
  }

  // A saved manual location opens straight into its search, so changing it
  // never depends on finding the Manual button first.
  function toggleLocation() {
    locationOpen = !locationOpen
    locationEditor.reset()
    if (locationOpen && locationSource === "manual") locationEditor.edit()
  }

  onOpenedChanged: {
    if (!opened) { cancelPreview(); locationOpen = false; browsing = ""; locationEditor.reset(); return }
    refresh()
    if (!locateProc.running) locateProc.running = true
    reloadCatalog()
  }

  Process {
    id: stateProc
    property int revision: 0
    command: [root.script, "panel-json"]
    onExited: Qt.callLater(function() { if (root.refreshPending) root.refresh() })
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (root.busy || root.previewing || stateProc.revision !== root.revision) {
          root.refreshPending = true
          return
        }
        try {
          var s = JSON.parse(String(text || "").trim())
          root.mode = s.mode || ""
          root.followSun = s.auto === true
          root.nightlight = s.nightlight || "off"
          root.nightlightState = s.nightlightState || "off"
          root.temperature = s.temperature || 4000
          if (!slider.dragging) root.shownTemperature = root.temperature
          root.lightTheme = s.lightTheme || ""
          root.darkTheme = s.darkTheme || ""
          root.lightBackground = s.lightBackground || ""
          root.darkBackground = s.darkBackground || ""
          root.lightBackgrounds = s.lightBackgrounds || []
          root.darkBackgrounds = s.darkBackgrounds || []
          root.nextChange = s.nextChange || ""
          root.nextEvent = s.nextEvent || ""
          root.sunrise = s.sunrise || ""
          root.sunset = s.sunset || ""
          root.issue = s.issue || ""
          root.location = s.location || ""
          root.locationSource = s.locationSource || "ip"
          root.place = s.place || ""
        } catch (e) { root.failure = "Could not read Auto Theme status." }
      }
    }
  }

  // Refreshes the automatic location when its cache is stale; a no-op for
  // manual coordinates and otherwise quick, so it runs on every open.
  Process {
    id: locateProc
    command: [root.script, "locate"]
    onExited: Qt.callLater(root.refresh)
  }

  Process {
    id: themesProc
    property bool pending: false
    command: [root.script, "themes-json"]
    onExited: if (pending) { pending = false; running = true }
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        // Unchanged output keeps the strips as they are, scroll and all.
        var raw = String(text || "")
        if (raw === root.catalogText) return
        root.catalogText = raw
        root.catalog = Catalog.parse(raw)
        root.themes = root.catalog.map(function(theme) { return theme.name })
      }
    }
  }

  // Themes and backgrounds can be installed or removed at any time; while the
  // panel is open it keeps up with them.
  Timer {
    interval: 30000
    running: root.opened
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      var now = new Date()
      root.minute = now.getHours() * 60 + now.getMinutes()
    }
  }

  Timer {
    interval: 5000
    running: root.opened
    repeat: true
    onTriggered: root.reloadCatalog()
  }

  Process {
    id: commandProc
    stderr: StdioCollector { id: commandError; waitForEnd: true }
    onExited: function(exitCode) {
      root.executing = false
      var message = String(commandError.text || "Could not apply the change.").trim()
      if (command[1] === "location") {
        if (exitCode === 0) Qt.callLater(locationEditor.reset)
        else locationEditor.error = message
      } else if (exitCode !== 0) {
        root.failure = message
      }
      Qt.callLater(function() {
        root.drain()
        root.refresh()
        root.reloadCatalog()
      })
    }
  }

  Timer {
    interval: Math.max(10, root.setting("refreshIntervalSec", 60)) * 1000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.label
    active: root.followSun
    tooltipText: ""
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    Flickable {
      id: keyCatcher
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.browsing ? root.back(false) : root.close()
      contentWidth: width
      contentHeight: column.implicitHeight
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: column
        width: parent.width
        spacing: Style.space(14)

        // The switch and the day it follows share one surface: Auto is the
        // strip, so it's at full strength only while Auto is chosen.
        BorderSurface {
          width: parent.width
          implicitHeight: modeCard.implicitHeight
          radius: Style.cornerRadius
          color: Style.normalFillFor(root.foreground, Commons.Color.accent)

          Column {
            id: modeCard
            width: parent.width
            bottomPadding: Style.spacing.md

            Segments {
              width: parent.width
              color: "transparent"
              caption: "Theme mode"
              options: [
                { value: "light", label: "Light", icon: "󰖨" },
                { value: "dark", label: "Dark", icon: "󰖔" },
                { value: "auto", label: "Auto", icon: "󰔎" }
              ]
              value: root.selection
              foreground: root.foreground
              fontFamily: root.fontFamily
              onSelected: function(value) { root.selectMode(value) }
            }

            Item {
              width: parent.width
              height: Style.spacing.sm
            }

            DayStrip {
              id: dayStrip
              x: Style.spacing.controlPaddingX
              width: parent.width - x * 2
              sunrise: root.issue === "" ? root.sunrise : ""
              sunset: root.issue === "" ? root.sunset : ""
              now: root.minute
              foreground: root.foreground
              opacity: root.followSun ? 1 : 0.45
              Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
            }

            Item {
              width: parent.width
              height: dayStrip.visible ? Style.spacing.sm : 0
            }

            Item {
              x: Style.spacing.controlPaddingX
              width: parent.width - x * 2
              height: Math.max(whereLabel.implicitHeight, sunTimes.implicitHeight)

              // The sun times depend on location, so this is where it changes.
              Item {
                id: where
                width: Math.min(whereLabel.implicitWidth, parent.width - sunTimes.implicitWidth - Style.spacing.lg)
                height: parent.height
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: "Location: " + (root.place || root.location || "not set")
                Keys.onReturnPressed: root.toggleLocation()
                Keys.onSpacePressed: root.toggleLocation()
                HoverHandler { id: whereHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.toggleLocation() }

                Text {
                  id: whereLabel
                  width: parent.width
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: root.whereText
                  color: root.locationOpen || whereHover.hovered || where.activeFocus || root.issue === "location" || root.issue === "sunwait" ? root.foreground : root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.underline: where.activeFocus
                  elide: Text.ElideRight
                  Behavior on color { ColorAnimation { duration: Style.duration(120) } }
                }

                Hint {
                  visible: whereHover.hovered && !root.locationOpen
                  text: root.issue === "sunwait" ? "Install sunwait from the AUR to enable Auto" : "Change location"
                }
              }

              Text {
                id: sunTimes
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.issue === "polar" ? "No sunrise or sunset today"
                  : dayStrip.ready ? "󰖜 " + root.sunrise + "   󰖛 " + root.sunset : ""
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
        }

        Location {
          id: locationEditor
          visible: root.opened && root.locationOpen
          width: parent.width
          location: root.location
          place: root.place
          source: root.locationSource
          locating: locateProc.running
          foreground: root.foreground
          dim: root.dim
          fontFamily: root.fontFamily
          onSave: function(coordinates, name) { root.run(["location", coordinates, name]) }
          onAutomatic: root.run(["location", "auto"])
        }

        PanelSeparator {
          width: parent.width
          foreground: root.foreground
        }

        Segments {
          width: parent.width
          caption: "Night light"
          options: [
            { value: "on", label: "On", icon: "󰛨" },
            { value: "off", label: "Off", icon: "󰹏" },
            { value: "auto", label: "Auto", icon: "󱠀" }
          ]
          value: root.nightlight
          foreground: root.foreground
          fontFamily: root.fontFamily
          onSelected: function(value) { root.selectNightlight(value) }
        }

        Warmth {
          id: slider
          width: parent.width
          foreground: root.foreground
          active: root.nightlightActive
          temperature: root.temperature
          onMoved: function(kelvin) { root.previewTemperature(kelvin) }
          onCommitted: function(kelvin) { root.saveTemperature(kelvin) }
          onCancelled: root.cancelPreview()
          HoverHandler { id: warmthHover }
          Hint {
            visible: warmthHover.hovered && !slider.dragging
            text: Kelvin.name(root.shownTemperature) + " · " + root.shownTemperature + "K · double-click to reset"
          }
        }

        PanelSeparator {
          width: parent.width
          foreground: root.foreground
        }

        Item {
          id: pair
          width: parent.width
          height: root.browsing ? browser.implicitHeight : cards.implicitHeight

          Row {
            id: cards
            width: parent.width
            spacing: Style.spacing.lg
            enabled: !root.browsing
            opacity: root.browsing ? 0 : 1
            scale: root.browsing ? 0.97 : 1
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: Style.duration(root.browsing ? 120 : 180); easing.type: Easing.OutCubic } }
            Behavior on scale {
              NumberAnimation { duration: Style.duration(root.browsing ? 120 : 180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
            }

            Repeater {
              id: slots
              model: ["light", "dark"]

              Pair {
                required property string modelData
                width: (cards.width - cards.spacing) / 2
                slot: modelData
                theme: root.themeFor(modelData)
                background: Catalog.backgroundIn(root.catalog, theme, root.backgroundFor(modelData))
                image: Catalog.slotImage(root.catalog, theme, background)
                current: root.mode === modelData
                foreground: root.foreground
                fontFamily: root.fontFamily
                onActivated: root.browse(modelData)
              }
            }
          }

          Column {
            id: browser
            width: parent.width
            spacing: Style.spacing.md
            enabled: root.browsing !== ""
            opacity: root.browsing ? 1 : 0
            scale: root.browsing ? 1 : 0.97
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: Style.duration(root.browsing ? 180 : 120); easing.type: Easing.OutCubic } }
            Behavior on scale {
              NumberAnimation { duration: Style.duration(root.browsing ? 180 : 120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
            }

            Item {
              width: parent.width
              height: Math.max(back.height, browserTitle.implicitHeight)

              PanelActionButton {
                id: back
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                iconText: Commons.I18n.rightToLeft ? "󰅂" : "󰅁"
                tooltipText: "Back"
                foreground: root.dim
                hoverColor: root.foreground
                fontFamily: root.fontFamily
                onClicked: root.back(true)
              }

              Text {
                id: browserTitle
                anchors.left: back.right
                anchors.leftMargin: Style.spacing.sm
                anchors.right: parent.right
                anchors.rightMargin: Style.spacing.sm
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: Catalog.modeGlyph(root.shelfSlot) + "  " + (root.shelfSlot === "light" ? "Light theme" : "Dark theme")
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.body
                font.weight: Font.Medium
                elide: Text.ElideRight
              }

            }

            Shelf {
              id: themeShelf
              width: parent.width
              tileWidth: Math.floor((width - Style.spacing.md * 2) / 2.4)
              caption: root.shelfSlot + " theme"
              tiles: Catalog.themeTiles(root.catalog, root.themes, root.shelfSlot)
              value: root.themeFor(root.shelfSlot)
              foreground: root.foreground
              fontFamily: root.fontFamily
              KeyNavigation.down: backgroundShelf
              onChosen: function(name) { root.chooseTheme(root.shelfSlot, name) }
            }

            PanelSectionHeader {
              text: "Background"
              foreground: root.foreground
              fontFamily: root.fontFamily
            }

            Shelf {
              id: backgroundShelf
              width: parent.width
              tileWidth: Math.floor((width - Style.spacing.md * 3) / 3.4)
              caption: root.shelfSlot + " background"
              tiles: Catalog.backgroundTiles(root.catalog, root.themeFor(root.shelfSlot), root.backgroundsFor(root.shelfSlot))
              value: Catalog.backgroundIn(root.catalog, root.themeFor(root.shelfSlot), root.backgroundFor(root.shelfSlot))
              foreground: root.foreground
              fontFamily: root.fontFamily
              KeyNavigation.up: themeShelf
              onChosen: function(name) { root.chooseBackground(root.shelfSlot, name) }
            }
          }
        }

        Text {
          visible: root.failure !== ""
          width: parent.width
          textFormat: Text.PlainText
          text: root.failure
          wrapMode: Text.Wrap
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
}
