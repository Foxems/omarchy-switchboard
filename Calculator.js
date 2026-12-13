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
const timeNames = new Map([["second", "s"], ["minute", "min"], ["hour", "h"], ["day", "d"]])

function unit(name) {
  const key = name.toLowerCase().replace(/^°(?=[cf]$)/, "")
  return units.get(timeNames.get(key.replace(/s$/, "")) || key)
}

function rounded(value) {
  return Number.isFinite(value) ? Number(value.toPrecision(15)) : null
}

function solve(input) {
  if (input.length > 128) return null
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
