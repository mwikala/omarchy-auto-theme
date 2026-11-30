.pragma library

// The engine's themes-json is read as untrusted data: bounded, typed, and
// limited to absolute paths without control characters.
function text(value, limit) {
  return typeof value === "string" && value.length <= limit && !/[\u0000-\u001f\u007f-\u009f]/.test(value)
}

function file(value) {
  return text(value, 4096) && (value === "" || value.charAt(0) === "/")
}

function parse(json) {
  var themes
  try { themes = JSON.parse(json) } catch (e) { return [] }
  if (!Array.isArray(themes)) return []

  return themes.slice(0, 128).filter(function(theme) {
    return theme && text(theme.name, 256) && theme.name !== "" && file(theme.preview) && Array.isArray(theme.backgrounds)
  }).map(function(theme) {
    return {
      name: theme.name,
      mode: theme.mode === "light" || theme.mode === "dark" ? theme.mode : "",
      preview: theme.preview,
      backgrounds: theme.backgrounds.slice(0, 32).filter(function(background) {
        return background && text(background.name, 256) && background.name !== ""
          && file(background.path) && background.path !== ""
      }).map(function(background) { return { name: background.name, path: background.path } })
    }
  })
}

function find(catalog, name) {
  for (var i = 0; i < catalog.length; i++)
    if (catalog[i].name === name) return catalog[i]
  return null
}

// Theme backgrounds are ordered by a numeric prefix: "1-dark-waters.jpg"
// reads as "Dark waters".
function backgroundLabel(name) {
  var base = name.replace(/\.[^.]+$/, "").replace(/^\d+[-_]/, "").replace(/[-_]/g, " ")
  return base.charAt(0).toUpperCase() + base.slice(1)
}

function modeGlyph(mode) {
  return mode === "light" ? "󰖨" : mode === "dark" ? "󰖔" : ""
}

// Themes made for the slot's mode come first, then those that don't say,
// then the rest, each marked with the mode it was made for.
function themeTiles(catalog, names, slot) {
  var source = catalog.length ? catalog : names.map(function(name) {
    return { name: name, mode: "", preview: "", backgrounds: [] }
  })
  function rank(theme) { return theme.mode === slot ? 0 : theme.mode === "" ? 1 : 2 }

  return source.map(function(theme, index) { return { theme: theme, index: index } })
    .sort(function(a, b) { return rank(a.theme) - rank(b.theme) || a.index - b.index })
    .map(function(entry) {
      var theme = entry.theme
      return {
        key: theme.name,
        label: theme.name,
        image: theme.preview,
        badge: rank(theme) === 2 ? modeGlyph(theme.mode) : ""
      }
    })
}

function backgroundTiles(catalog, theme, names) {
  var entry = find(catalog, theme)
  var backgrounds = entry ? entry.backgrounds : names.map(function(name) { return { name: name, path: "" } })

  return backgrounds.map(function(background) {
    return { key: background.name, label: backgroundLabel(background.name), image: background.path }
  })
}

// Unpinned slots use the theme's first background, as the engine does.
function backgroundIn(catalog, theme, background) {
  if (background) return background
  var entry = find(catalog, theme)
  return entry && entry.backgrounds.length ? entry.backgrounds[0].name : ""
}

// What the slot will look like: its background, else the theme's preview.
function slotImage(catalog, theme, background) {
  var entry = find(catalog, theme)
  if (!entry) return ""
  var name = backgroundIn(catalog, theme, background)
  for (var i = 0; i < entry.backgrounds.length; i++)
    if (entry.backgrounds[i].name === name) return entry.backgrounds[i].path
  return entry.preview
}
