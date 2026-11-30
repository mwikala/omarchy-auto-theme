.pragma library

// Approximates the colour of a black body at this temperature (Tanner
// Helland's fit), close enough to preview what hyprsunset will do.
function color(kelvin) {
  var t = kelvin / 100
  var red = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592)
  var green = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492)
  var blue = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307
  function channel(value) { return Math.max(0, Math.min(255, value)) / 255 }
  return Qt.rgba(channel(red), channel(green), channel(blue), 1)
}

// Bands follow familiar light sources, from barely tinted to candlelight.
function name(kelvin) {
  if (kelvin >= 5100) return "Subtle"
  if (kelvin >= 4400) return "Soft"
  if (kelvin >= 3700) return "Warm"
  if (kelvin >= 3000) return "Cosy"
  return "Candlelight"
}
