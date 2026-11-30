import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Catalog.js" as Catalog

ShellRoot {
  Window {
    id: window
    visible: true
    width: 600
    height: 600
    property var failures: []
    property bool restored: false
    property var saved: ({})
    property string draft: ""
    property string picked: ""

    function check(condition, message) {
      if (!condition) failures.push(message)
    }

    function palette(background, foreground) {
      Commons.Color.background = background
      Commons.Color.foreground = foreground
      Commons.Color.accent = foreground
      Commons.Color.shellValues = Object.assign({}, Commons.Color.shellValues, {
        "popups.background": background,
        "popups.background-alpha": "1",
        "popups.text": foreground
      })
    }

    function texts(node, found) {
      found = found || []
      if (node.textFormat !== undefined && node.text !== undefined) found.push(node)
      for (var child of node.children || []) texts(child, found)
      return found
    }

    function checkShelf(foreground) {
      var labels = window.texts(shelf).filter(function(label) { return label.text === shelf.tiles[1].label })
      window.check(labels.length === 1, "shelf tile must be visible")
      if (!labels.length) return
      window.check(labels[0].textFormat === Text.PlainText, "shelf labels must remain literal")
      window.check(labels[0].color.toString() === foreground, "selected tile text must follow the palette")
    }

    function checkCatalog() {
      window.check(Catalog.parse("nope").length === 0 && Catalog.parse("{}").length === 0, "catalog must be a JSON array")
      var parsed = Catalog.parse(JSON.stringify([
        { name: "Nord", mode: "dark", preview: "/themes/nord/preview.png", backgrounds: [
          { name: "1-black-moon.jpg", path: "/themes/nord/backgrounds/1-black-moon.jpg" },
          { name: "relative.jpg", path: "relative.jpg" },
          { name: "tab\tname.jpg", path: "/x.jpg" },
          null
        ] },
        { name: "White", mode: "light", preview: "", backgrounds: [] },
        { name: "Custom", mode: "<b>dusk</b>", preview: "", backgrounds: [] },
        { name: "Escape", mode: "dark", preview: "../preview.png", backgrounds: [] },
        { name: "Broken\nname", mode: "dark", preview: "", backgrounds: [] },
        { name: "Shapeless", mode: "dark", preview: "" }
      ]))
      window.check(parsed.length === 3, "invalid themes must be dropped")
      window.check(parsed[0].backgrounds.length === 1, "invalid backgrounds must be dropped")
      window.check(parsed[2].mode === "", "unknown modes must be cleared")
      var many = []
      for (var i = 0; i < 200; i++) many.push({ name: "T" + i, mode: "dark", preview: "", backgrounds: Array(40).fill({ name: "b.jpg", path: "/b.jpg" }) })
      var bounded = Catalog.parse(JSON.stringify(many))
      window.check(bounded.length === 128 && bounded[0].backgrounds.length === 32, "catalog collections must be bounded")

      var tiles = Catalog.themeTiles(parsed, [], "light")
      window.check(tiles.map(function(tile) { return tile.key }).join() === "White,Custom,Nord", "slot themes must come first")
      window.check(tiles[0].badge === "" && tiles[2].badge === "󰖔", "other-mode themes must be marked")
      window.check(Catalog.themeTiles([], ["A"], "dark")[0].key === "A", "theme names must work without a catalog")
      var backgrounds = Catalog.backgroundTiles(parsed, "Nord", [])
      window.check(backgrounds.length === 1 && backgrounds[0].label === "Black moon", "only real backgrounds must be listed")
      window.check(Catalog.backgroundIn(parsed, "Nord", "") === "1-black-moon.jpg", "unpinned slots must use the first background")
      window.check(Catalog.slotImage(parsed, "Nord", "") === "/themes/nord/backgrounds/1-black-moon.jpg", "the slot must show its background")
      window.check(Catalog.slotImage(parsed, "White", "") === "", "themes without backgrounds must show their preview")
    }

    function query(name) {
      city.edit()
      city.revision++
      city.suggestions = []
      city.query = name
      city.lookup()
    }

    function input(node) {
      if (node.placeholderText === "Search city") return node
      for (var child of node.children || []) {
        var field = input(child)
        if (field) return field
      }
      return null
    }

    Column {
      id: controls
      Shelf {
        id: shelf
        width: 300
        tiles: [
          { key: "z.jpg", label: "First" },
          { key: "a.jpg", label: "<img src='https://example.invalid/tracker'>" },
          { key: "b.jpg", label: "Second" },
          { key: "c.jpg", label: "Third" },
          { key: "d.jpg", label: "Fourth" }
        ]
        value: "a.jpg"
        onChosen: function(key) { window.picked = key }
      }
      Location { id: city; width: 360 }
      Warmth { id: warmth; width: 360 }
      Hint { id: hint; text: "<img src='https://example.invalid/tracker'>" }
    }

    Connections {
      target: warmth
      function onCommitted(temperature) { window.restored = temperature === 4000 }
    }

    Connections {
      target: city
      function onSave(coordinates, name) { window.saved = { coordinates: coordinates, name: name } }
    }

    Timer {
      interval: 100
      running: true
      onTriggered: {
        window.check(!window.input(city), "automatic location must not create an input")
        window.check(hint.contentItem.textFormat === Text.PlainText && hint.contentItem.text === hint.text, "tooltip markup must remain literal")
        city.source = "manual"
        city.place = "London"
        window.check(!window.input(city), "saved manual location must not create an input")
        city.edit()
        var field = window.input(city)
        window.check(field && field.text === "London", "manual edit must create the saved city input")
        window.check(field && field.width === city.width && field.height > 0, "loaded input must retain its layout")
        shelf.forceActiveFocus()
        window.check(field && field.readOnly, "unfocused input must not read clipboard text")
        if (field) field.forceActiveFocus()
        window.check(field && field.readOnly, "focused input must never enable native clipboard reads")
        city.source = "ip"
        window.check(shelf.selectedIndex === 1 && shelf.currentIndex === 1, "shelf must start on the selection")
        window.checkCatalog()
        window.check(city.coordinates("51.51, -0.13") === "51.51 -0.13", "coordinate normalization")
        window.check(city.coordinates("91, 2") === "", "coordinate bounds")
        window.check(city.results('{"results":[{"name":"Invalid","latitude":999,"longitude":2}]}').length === 0, "geocoder validation")
        window.check(city.results('{"results":{}}').length === 0, "non-array geocoder results must be rejected")
        window.check(city.results('{"results":[null,{}, {"name":"Bad","admin1":{},"latitude":1,"longitude":2}]}').length === 0, "invalid geocoder shapes must be rejected")
        window.check(city.results(JSON.stringify({ results: [{ name: "x".repeat(129), latitude: 1, longitude: 2 }] })).length === 0, "long geocoder names must be rejected")
        window.check(city.results(JSON.stringify({ results: Array(20).fill({ name: "City", latitude: 1, longitude: 2 }) })).length === 5, "geocoder collections must be bounded")
        city.editing = true
        city.revision = 3
        city.reset()
        window.check(!city.editing && city.revision === 4, "reset must invalidate active searches")
        window.check(!window.input(city), "reset must destroy the input")
        warmth.adjust(2500)
        warmth.restore()
        window.check(warmth.preview === 4000 && window.restored, "slider reset")
        window.palette("#15191e", "#e6eef5")
        window.query("Paris")
      }
    }

    Timer { interval: 200; running: true; onTriggered: window.query("Berlin") }

    Timer {
      interval: 300
      running: true
      onTriggered: {
        window.checkShelf("#e6eef5")
        window.palette("#f4f0e8", "#252a30")
        shelf.foreground = "#252a30"
      }
    }

    Timer {
      interval: 650
      running: true
      onTriggered: {
        window.checkShelf("#252a30")
        shelf.forceActiveFocus()
        for (var step = 0; step < 10; step++) shelf.move(1)
        window.check(shelf.currentIndex === 4, "shelf cursor must stop at the end")
        shelf.choose(shelf.currentIndex)
        window.check(window.picked === "d.jpg", "choosing must report the tile")
        window.palette("#15191e", "#e6eef5")
        window.check(city.suggestions.length === 1 && city.suggestions[0].name === "Berlin", "latest city query must win")
        window.query("Paris")
        city.reset()
        window.check(!window.input(city), "cancelling a pending search must destroy the input")
      }
    }

    Timer {
      interval: 1100
      running: true
      onTriggered: {
        window.check(city.suggestions.length === 0 && !city.editing, "cancelled search must stay closed")
        window.check(shelf.contentX > 0, "moving the cursor must scroll it into view")
        city.source = "manual"
        city.edit()
        var field = window.input(city)
        if (field) {
          field.text = "Berlin"
          field.edited()
        }
        window.check(city.query === "Berlin", "editing must update the search query")
        city.pick({ name: "Berlin", latitude: 52.52, longitude: 13.41 })
        window.check(!window.input(city), "selecting a city must destroy the input")
        window.check(window.saved.name === "Berlin" && window.saved.coordinates === "52.52 13.41", "city selection must save coordinates")
        city.edit()
        city.query = "51.51, -0.13"
        city.commit()
        window.check(!window.input(city) && window.saved.coordinates === "51.51 -0.13", "saving coordinates must destroy the input")
        city.edit()
        controls.visible = false
        window.check(!window.input(city) && !city.editing, "hiding the panel must destroy and reset the input")
        controls.visible = true
        window.check(!window.input(city), "reopening the panel must not recreate an input")
        city.edit()
        for (var child of city.children)
          if (child.caption === "Location") child.selected("auto")
        window.check(!window.input(city) && !city.editing, "automatic mode must destroy the input")
        city.edit()
        city.paste(false)
      }
    }

    Timer {
      interval: 1400
      running: true
      onTriggered: {
        window.check(city.query === "Berlin", "explicit paste must insert bounded text")
        var field = window.input(city)
        field.selectAll()
        field.replace("Paris")
        city.paste(false)
        field.replace("X")
        window.draft = city.query
      }
    }

    Timer {
      interval: 1700
      running: true
      onTriggered: {
        window.check(city.query === window.draft, "paste must not overwrite edits made while reading")
        city.paste(false)
        controls.visible = false
      }
    }

    Timer {
      interval: 2100
      running: true
      onTriggered: {
        controls.visible = true
        window.check(!window.input(city) && !city.editing, "late paste must not recreate a closed input")
        console.log(window.failures.length ? "FAIL: " + window.failures.join(", ")
          : "PASS: shelf palette and navigation, theme catalog, coordinates, geocoder validation, city-search races, editor lifetime, bounded paste, literal tooltips, slider reset")
        Qt.quit()
      }
    }
  }
}
