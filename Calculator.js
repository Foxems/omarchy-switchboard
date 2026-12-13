// A blank result means "keep searching"; a forced expression starts with '='.
function calculate(input) {
  const text = input.trim()
  if (text.length > 128 || !/^[=0-9.,()+*/%\s-]+$/.test(text)) return null
  if (!text.startsWith("=") && !/[+*/%]|.-/.test(text)) return null
  const source = text.replace(/^=/, "").replace(/,/g, ".")
  let pos = 0

  function take(token) {
    while (/\s/.test(source.charAt(pos))) pos++
    if (source.charAt(pos) !== token) return false
    pos++
    return true
  }

  function factor() {
    if (take("-")) return -factor()
    if (take("+")) return factor()
    let value
    if (take("(")) {
      value = sum()
      if (!take(")")) return NaN
    } else {
      const match = /^(?:\d+\.?\d*|\.\d+)/.exec(source.slice(pos))
      if (!match) return NaN
      pos += match[0].length
      value = Number(match[0])
    }
    return take("%") ? value / 100 : value
  }

  function product() {
    let value = factor()
    while (true) {
      if (take("*")) value *= factor()
      else if (take("/")) {
        const divisor = factor()
        value = divisor === 0 ? NaN : value / divisor
      }
      else return value
    }
  }

  function sum() {
    let value = product()
    while (true) {
      if (take("+")) value += product()
      else if (take("-")) value -= product()
      else return value
    }
  }

  const result = sum()
  return pos === source.length && Number.isFinite(result) ? Number(result.toPrecision(15)) : null
}
