.pragma library
// Keeps quiet text and warnings readable in every theme. Colors have r, g and b
// from 0 to 1. The target is the usual 4.5:1 for small text.
const target = 4.5
const known = new Map()

function luminance(color) {
  const part = value => value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4)
  return 0.2126 * part(color.r) + 0.7152 * part(color.g) + 0.0722 * part(color.b)
}

function ratio(a, b) {
  const one = luminance(a)
  const two = luminance(b)
  return (Math.max(one, two) + 0.05) / (Math.min(one, two) + 0.05)
}

function mix(from, to, share) {
  const part = key => from[key] + (to[key] - from[key]) * share
  return { r: part("r"), g: part("g"), b: part("b") }
}

function remember(name, colors, work) {
  const key = name + colors.map(color => [color.r, color.g, color.b].join()).join(";")
  if (!known.has(key)) {
    if (known.size > 40) known.clear()
    known.set(key, work())
  }
  return known.get(key)
}

// The lowest opacity from 0.6 to 0.9 at which text still reads on a background.
function quiet(text, background) {
  return remember("quiet", [text, background], () => {
    for (let opacity = 60; opacity < 90; opacity += 5) {
      if (ratio(mix(background, text, opacity / 100), background) >= target) return opacity / 100
    }
    return 0.9
  })
}

// How much of the text color a warning needs before it reads on a background.
function share(warning, text, background) {
  return remember("share", [warning, text, background], () => {
    for (let part = 0; part < 100; part += 10) {
      if (ratio(mix(warning, text, part / 100), background) >= target) return part / 100
    }
    return 1
  })
}
