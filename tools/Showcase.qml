import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Catalog.js" as Catalog

// Marketplace and README images, drawn from the plugin's own components with
// real theme data. SCENE picks the output: "preview" (1280x800 card) or
// "screenshot" (the panel alone).
ShellRoot {
  Window {
    id: win

    readonly property string scene: Quickshell.env("SCENE") || "preview"
    property var catalog: []
    readonly property color foreground: Commons.Color.popups.text
    readonly property color dim: Qt.darker(foreground, 1.4)
    readonly property string fontFamily: Style.font.family
    readonly property string headline: "Adwaita Sans"
    readonly property string lightTheme: "Lupine"
    readonly property string darkTheme: "Tokyo Night"

    visible: true
    width: scene === "preview" ? 1024 : main.width + 48
    height: scene === "preview" ? 640 : main.height + 48
    color: Commons.Color.background

    FileView {
      path: Quickshell.env("CATALOG")
      blockLoading: true
      onLoaded: win.catalog = Catalog.parse(text())
    }

    // The window's own colour isn't part of a grab.
    Rectangle {
      anchors.fill: parent
      color: Commons.Color.background
    }

    // Soft daylight and night glows behind everything.
    Glow { originX: 760; originY: 40; reach: 360; tint: "#ffb938"; strength: 0.2 }
    Glow { originX: 860; originY: 600; reach: 440; tint: "#3b4266"; strength: 0.8 }
    Glow { originX: 40; originY: 620; reach: 340; tint: Commons.Color.accent; strength: 0.1 }

    Column {
      visible: win.scene === "preview"
      x: 64
      anchors.verticalCenter: parent.verticalCenter
      width: 400
      spacing: 0

      Text {
        text: "OMARCHY SHELL PLUGIN"
        color: Commons.Color.accent
        font.family: win.headline
        font.pixelSize: 12
        font.weight: Font.DemiBold
        font.letterSpacing: 2
      }

      Item { width: 1; height: 18 }

      Text {
        text: "Auto Theme"
        color: win.foreground
        font.family: win.headline
        font.pixelSize: 62
        font.weight: Font.Bold
        font.letterSpacing: -1.5
      }

      Item { width: 1; height: 10 }

      Text {
        width: parent.width
        wrapMode: Text.Wrap
        text: "Switches Omarchy between your light and dark theme at sunrise and sunset."
        color: win.foreground
        lineHeight: 1.15
        font.family: win.headline
        font.pixelSize: 24
      }

      Item { width: 1; height: 22 }

      Text {
        width: parent.width
        wrapMode: Text.Wrap
        text: "Each mode keeps its own background. Choose Light or Dark by hand and it holds until you pick Auto."
        color: win.dim
        lineHeight: 1.25
        font.family: win.headline
        font.pixelSize: 16
      }

      Item { width: 1; height: 34 }

      Column {
        spacing: 14

        Repeater {
          model: [
            { icon: "󰍎", text: "Sun times for your location, found automatically" },
            { icon: "󰸉", text: "Themes and backgrounds chosen from their previews" },
            { icon: "󰛨", text: "Night light from 2500K to 5500K, on its own schedule" }
          ]

          Row {
            required property var modelData
            spacing: 14

            Rectangle {
              width: 30
              height: 30
              radius: 15
              color: Util.alpha(win.foreground, 0.08)

              Text {
                anchors.centerIn: parent
                text: modelData.icon
                color: win.foreground
                font.family: win.fontFamily
                font.pixelSize: 15
              }
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: modelData.text
              color: win.foreground
              font.family: win.headline
              font.pixelSize: 15
            }
          }
        }
      }
    }

    // The browser sits behind the main panel, the way it opens from a card.
    Surface {
      id: browser
      visible: win.scene === "preview"
      x: 640
      y: 64
      scale: 0.92
      transformOrigin: Item.TopRight
      opacity: 0.94

      Column {
        width: 344
        spacing: Style.spacing.md

        Row {
          spacing: Style.spacing.sm

          Text {
            text: "󰅁"
            color: win.dim
            font.family: win.fontFamily
            font.pixelSize: Style.font.icon
          }

          Text {
            text: "󰖔  Dark theme"
            color: win.foreground
            font.family: win.fontFamily
            font.pixelSize: Style.font.body
            font.weight: Font.Medium
          }
        }

        Shelf {
          width: parent.width
          tileWidth: Math.floor((width - Style.spacing.md * 2) / 2.4)
          tiles: Catalog.themeTiles(win.catalog, [], "dark")
          value: win.darkTheme
          foreground: win.foreground
        }

        PanelSectionHeader {
          text: "Background"
          foreground: win.foreground
        }

        Shelf {
          width: parent.width
          tileWidth: Math.floor((width - Style.spacing.md * 3) / 3.4)
          tiles: Catalog.backgroundTiles(win.catalog, win.darkTheme, [])
          value: Catalog.backgroundIn(win.catalog, win.darkTheme, "")
          foreground: win.foreground
        }
      }
    }

    Surface {
      id: main
      x: win.scene === "preview" ? 560 : 24
      y: win.scene === "preview" ? (win.height - height) / 2 + 40 : 24

      Column {
        width: 344
        spacing: 14

        BorderSurface {
          width: parent.width
          implicitHeight: modeCard.implicitHeight
          radius: Style.cornerRadius
          color: Style.normalFillFor(win.foreground, Commons.Color.accent)

          Column {
            id: modeCard
            width: parent.width
            bottomPadding: Style.spacing.md

            Segments {
              width: parent.width
              color: "transparent"
              options: [
                { value: "light", label: "Light", icon: "󰖨" },
                { value: "dark", label: "Dark", icon: "󰖔" },
                { value: "auto", label: "Auto", icon: "󰔎" }
              ]
              value: "auto"
              foreground: win.foreground
            }

            Item { width: 1; height: Style.spacing.sm }

            DayStrip {
              x: Style.spacing.controlPaddingX
              width: parent.width - x * 2
              sunrise: "07:42"
              sunset: "16:04"
              now: 17 * 60 + 20
              foreground: win.foreground
            }

            Item { width: 1; height: Style.spacing.sm }

            Item {
              x: Style.spacing.controlPaddingX
              width: parent.width - x * 2
              height: place.implicitHeight

              Text {
                id: place
                text: "󰍎 London"
                color: win.dim
                font.family: win.fontFamily
                font.pixelSize: Style.font.caption
              }

              Text {
                anchors.right: parent.right
                text: "󰖜 07:42   󰖛 16:04"
                color: win.dim
                font.family: win.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
        }

        PanelSeparator { width: parent.width; foreground: win.foreground }

        Segments {
          width: parent.width
          options: [
            { value: "on", label: "On", icon: "󰛨" },
            { value: "off", label: "Off", icon: "󰹏" },
            { value: "auto", label: "Auto", icon: "󱠀" }
          ]
          value: "auto"
          foreground: win.foreground
        }

        Warmth {
          width: parent.width
          temperature: 3400
          active: true
          foreground: win.foreground
        }

        PanelSeparator { width: parent.width; foreground: win.foreground }

        Row {
          width: parent.width
          spacing: Style.spacing.lg

          Repeater {
            model: ["light", "dark"]

            Pair {
              required property string modelData
              width: (344 - Style.spacing.lg) / 2
              slot: modelData
              theme: modelData === "light" ? win.lightTheme : win.darkTheme
              background: Catalog.backgroundIn(win.catalog, theme, "")
              image: Catalog.slotImage(win.catalog, theme, "")
              current: modelData === "dark"
              foreground: win.foreground
            }
          }
        }
      }
    }

    component Glow: Shape {
      id: glow
      property real originX: 0
      property real originY: 0
      property real reach: 400
      property color tint: "white"
      property real strength: 0.2
      visible: win.scene === "preview"
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeWidth: -1
        fillGradient: RadialGradient {
          centerX: glow.originX
          centerY: glow.originY
          centerRadius: glow.reach
          focalX: glow.originX
          focalY: glow.originY
          GradientStop { position: 0; color: Util.alpha(glow.tint, glow.strength) }
          GradientStop { position: 1; color: Util.alpha(glow.tint, 0) }
        }
        PathRectangle { x: 0; y: 0; width: win.width; height: win.height }
      }
    }

    // A popup surface like the shell's own panels, lifted by a soft shadow.
    component Surface: Item {
      default property alias content: inner.data
      width: inner.childrenRect.width + 32
      height: inner.childrenRect.height + 32

      Rectangle {
        id: silhouette
        anchors.fill: parent
        radius: Style.cornerRadius
        color: "#000000"
        visible: false
      }

      MultiEffect {
        visible: win.scene === "preview"
        anchors.fill: silhouette
        source: silhouette
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.6
        shadowBlur: 1.0
        shadowVerticalOffset: 16
      }

      BorderSurface {
        anchors.fill: parent
        radius: Style.cornerRadius
        color: Commons.Color.popups.background
        borderSpec: Border.localOrSurfaceSpec("popups", "border", Commons.Color.popups.border, Commons.Color.popups.border, Style.normalBorderWidth)
      }

      Item {
        id: inner
        x: 16
        y: 16
        width: childrenRect.width
        height: childrenRect.height
      }
    }

    Timer {
      interval: 1500
      running: true
      onTriggered: win.contentItem.grabToImage(function(image) {
        image.saveToFile(Quickshell.env("OUT"))
        Qt.quit()
      })
    }
  }
}
