// Factors are relative to the first unit in each group. Decimal and binary
// byte units stay distinct, even when the query is typed in lowercase.
const units = new Map()
function group(factors) {
  for (const [symbol, scale] of Object.entries(factors)) {
    units.set(symbol.toLowerCase(), { symbol, scale, group: factors })
  }
}
group({ m: 1, mm: 0.001, cm: 0.01, km: 1000, in: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344 })
group({ g: 1, mg: 0.001, kg: 1000, lb: 453.59237, oz: 28.349523125 })
group({ s: 1, ms: 0.001, min: 60, h: 3600, d: 86400 })
group({ B: 1, kB: 1e3, MB: 1e6, GB: 1e9, TB: 1e12, KiB: 1024, MiB: 1024 ** 2, GiB: 1024 ** 3, TiB: 1024 ** 4 })
group({ C: 1, F: 5 / 9 })
group({ px: 1, rem: 16 })
group({ L: 1, mL: 0.001, gal: 3.785411784 })
group({ mph: 1.609344, kph: 1 })
const timeNames = new Map([["second", "s"], ["minute", "min"], ["hour", "h"], ["day", "d"]])

function unit(name) {
  const key = name.toLowerCase().replace(/^°(?=[cf]$)/, "")
  return units.get(timeNames.get(key.replace(/s$/, "")) || key)
}

function rounded(value) {
  return Number.isFinite(value) ? Number(value.toPrecision(15)) : null
}

function colorResult(text) {
  const hex = /^#([a-f\d]{3}|[a-f\d]{6})$/i.exec(text)
  const rgb = /^rgb\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$/i.exec(text)
  if (!hex && !rgb) return null
  const bytes = rgb ? rgb.slice(1).map(Number)
    : hex[1].match(hex[1].length === 3 ? /./g : /../g).map(part => parseInt(part.padEnd(2, part), 16))
  if (bytes.some(c => c > 255)) return null
  const swatch = "#" + bytes.map(c => c.toString(16).padStart(2, "0")).join("").toUpperCase()
  const [r, g, b] = bytes.map(c => c / 255)
  const high = Math.max(r, g, b)
  const low = Math.min(r, g, b)
  const delta = high - low
  const light = (high + low) / 2
  const sat = delta ? delta / (1 - Math.abs(2 * light - 1)) : 0
  const hue = !delta ? 0 : high === r ? (g - b) / delta : high === g ? (b - r) / delta + 2 : (r - g) / delta + 4
  const hsl = `hsl(${Math.round(hue * 60 + 360) % 360}, ${Math.round(sat * 100)}%, ${Math.round(light * 100)}%)`
  return { value: swatch, swatch, alternatives: [`rgb(${bytes.join(", ")})`, hsl] }
}

function developerResult(text) {
  if (/^(#|rgb\()/i.test(text)) return colorResult(text)
  const ratio = /^([1-9]\d{0,7})\s*[:x×]\s*([1-9]\d{0,7})$/i.exec(text)
  if (ratio) {
    const width = Number(ratio[1])
    const height = Number(ratio[2])
    let a = width, b = height
    while (b) [a, b] = [b, a % b]
    return { value: `${width / a}:${height / a}` }
  }
  const base = /^(0x[\da-f]+|0b[01]+|\d+)(?:\s+(?:to|in|na)\s+(hex|bin(?:ary)?|dec(?:imal)?))?$/i.exec(text)
  if (!base || (!base[2] && /^\d+$/.test(base[1]))) return null
  const n = Number(base[1])
  if (!Number.isSafeInteger(n)) return null
  const values = { dec: String(n), hex: "0x" + n.toString(16).toUpperCase(), bin: "0b" + n.toString(2) }
  const value = values[(base[2] || "dec").toLowerCase().slice(0, 3)]
  return { value, alternatives: Object.values(values).filter(other => other !== value) }
}

function speed(text) {
  // Mbps means megabits/s; MB/s and MBps mean megabytes/s.
  const parts = /^([kmgt]?i?)([bB])(?:ps|\/s)$/i.exec(text)
  if (!parts) return null
  const bytes = unit(parts[1] + "B")
  if (!bytes) return null
  const bits = parts[2] === "b"
  return { scale: bytes.scale / (bits ? 8 : 1), symbol: bits ? bytes.symbol.slice(0, -1) + "bps" : bytes.symbol + "/s" }
}

function duration(seconds) {
  if (!Number.isFinite(seconds) || seconds <= 0 || seconds > Number.MAX_SAFE_INTEGER) return null
  const total = Math.ceil(seconds)
  const parts = [[Math.floor(total / 3600), "h"], [Math.floor(total / 60) % 60, "min"], [total % 60, "s"]]
  return { value: parts.filter(pair => pair[0]).map(pair => pair.join(" ")).join(" ") }
}

function everyday(text) {
  const scaled = /^(\d{1,6})\s*[x×]\s*(\d{1,6})\s*(?:at|@|při)\s*(\d+(?:\.\d+)?)%$/i.exec(text)
  if (scaled) {
    const scale = Number(scaled[3]) / 100
    if (scale < 0.1 || scale > 10 || !Number(scaled[1]) || !Number(scaled[2])) return null
    return { value: `${Math.round(scaled[1] / scale)}x${Math.round(scaled[2] / scale)}` }
  }
  const quantity = /^(\d+(?:\.\d+)?)\s*(.+)$/.exec(text)
  if (!quantity) return null
  const n = Number(quantity[1])
  const rest = quantity[2]
  const vat = /^(with|without|s|bez)\s+(\d+(?:\.\d+)?)%\s*(vat|dph)$/i.exec(rest)
  if (vat) {
    const factor = 1 + Number(vat[2]) / 100
    const price = /^(with|s)$/i.test(vat[1]) ? n * factor : n / factor
    return { value: Number(price.toFixed(2)), decimals: 2 }
  }
  const change = /^->\s*(\d+(?:\.\d+)?)$/.exec(rest)
  if (change && n) return { value: Number(((Number(change[1]) / n - 1) * 100).toFixed(4)), symbol: "%" }
  const frame = /^(hz|fps|ms)\s+(?:to|in|na)\s+(hz|fps|ms)$/i.exec(rest)
  if (frame && n && (/^ms$/i.test(frame[1]) !== /^ms$/i.test(frame[2]))) {
    return { value: Number((1000 / n).toFixed(4)), symbol: frame[2].toLowerCase() }
  }
  const transfer = /^([kmgt]?i?b)\s+(?:at|@|při)\s*(\d+(?:\.\d+)?)\s*(\S+)$/i.exec(rest)
  if (transfer) {
    const size = unit(transfer[1])
    const rate = speed(transfer[3])
    if (!size || !rate) return null
    return duration(n * size.scale / (Number(transfer[2]) * rate.scale))
  }
  const rates = /^(\S+)\s+(?:to|in|na)\s+(\S+)$/i.exec(rest)
  if (rates) {
    const from = speed(rates[1]), to = speed(rates[2])
    if (from && to) return { value: rounded(n * from.scale / to.scale), symbol: to.symbol }
  }
  return null
}

function solve(input) {
  if (input.length > 128) return null
  const text = input.trim().replace(/^=\s*/, "")
  const developer = developerResult(text) || everyday(text.replace(/,/g, "."))
  if (developer) return developer
  const conversion = /^=?\s*([+-]?(?:\d+[.,]?\d*|[.,]\d+))\s*(°?[a-z]+)\s+(?:to|in|na)\s+(°?[a-z]+)$/i.exec(input.trim())
  if (!conversion) {
    const value = calculate(input)
    return value === null ? null : { value, symbol: "" }
  }
  const from = unit(conversion[2])
  const to = unit(conversion[3])
  if (!from || !to || from.group !== to.group) return null
  const amount = Number(conversion[1].replace(",", "."))
  const base = (amount - (from.symbol === "F" ? 32 : 0)) * from.scale
  const value = rounded(base / to.scale + (to.symbol === "F" ? 32 : 0))
  return value === null ? null : { value, symbol: to.symbol }
}

// A blank result means "keep searching"; a forced expression starts with '='.
function calculate(input) {
  const text = input.trim()
  if (text.length > 128) return null
  if (!text.startsWith("=") && !/[+*/%^]|.-|sqrt/i.test(text)) return null
  const source = text.toLowerCase().replace(/^=/, "").replace(/,/g, ".").replace(/%\s*of\b/g, "%*")
  let pos = 0

  function take(token) {
    while (/\s/.test(source.charAt(pos))) pos++
    if (!source.startsWith(token, pos)) return false
    pos += token.length
    return true
  }

  function factor() {
    if (take("-")) return -factor()
    if (take("+")) return factor()
    let value
    const sqrt = take("sqrt")
    if (take("(")) {
      value = sum()
      if (!take(")")) return NaN
      if (sqrt) value = Math.sqrt(value)
    } else {
      if (sqrt) return NaN
      const match = /^(?:\d+\.?\d*|\.\d+)/.exec(source.slice(pos))
      if (!match) return NaN
      pos += match[0].length
      value = Number(match[0])
    }
    if (take("%")) value /= 100
    if (take("^")) value = Math.pow(value, factor())
    return Number.isFinite(value) ? value : NaN
  }

  function product() {
    let value = factor()
    while (true) {
      if (take("*")) value *= factor()
      else if (take("/")) {
        const divisor = factor()
        value = divisor === 0 ? NaN : value / divisor
      } else return value
      if (!Number.isFinite(value)) return NaN
    }
  }

  function sum() {
    let value = product()
    while (true) {
      const sign = take("+") ? 1 : take("-") ? -1 : 0
      if (!sign) return value
      const start = pos
      const term = product()
      // A standalone percentage after + or - is relative to the running total.
      const relative = /^\s*[\d.]+\s*%\s*$/.test(source.slice(start, pos))
      value += sign * term * (relative ? value : 1)
    }
  }

  const result = sum()
  return pos === source.length ? rounded(result) : null
}
