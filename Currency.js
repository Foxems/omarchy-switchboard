const codes = "EUR USD JPY CZK DKK GBP HUF PLN RON SEK CHF ISK NOK TRY AUD BRL CAD CNY HKD IDR ILS INR KRW MXN MYR NZD PHP SGD THB ZAR".split(" ")
const symbols = new Map([["$", "USD"], ["€", "EUR"], ["£", "GBP"], ["KČ", "CZK"], ["¥", "JPY"]])

function code(token) {
  const upper = token.toUpperCase()
  return symbols.get(upper) || (codes.includes(upper) ? upper : "")
}

function single(input, home, allowSame) {
  const match = /^=?\s*([$€£¥])?\s*([+-]?(?:\d+[.,]?\d*|[.,]\d+))\s*([a-z]{3}|kč|[$€£¥])?(?:\s+(?:(?:to|in|na)\s+)?([a-z]{3}|kč|[$€£¥]))?$/i.exec(input.trim())
  if (!match) return null
  const from = code(match[1] || match[3] || "")
  const target = match[1] && match[3] ? match[3] : match[4]
  if (!from || (match[1] && match[3] && match[4])) return null
  const to = target ? code(target) : home
  if (!to || (!allowSame && from === to) || !codes.includes(to)) return null
  return { amount: Number(match[2].replace(",", ".")), from, to }
}

function parse(input, home) {
  if (input.length > 128 || !/[$€£¥]|[a-z]{3}|kč/i.test(input)) return null
  const pair = single(input, home)
  if (pair) return pair
  const expression = input.trim().replace(/^=\s*/, "")
  const suffix = /\s+(?:to|in|na)\s+(\S+)$/i.exec(expression)
  const to = suffix ? code(suffix[1]) : home
  if (!codes.includes(to)) return null
  const source = suffix ? expression.slice(0, suffix.index) : expression
  if (!/[+*/-]/.test(source)) return null
  const pieces = source.split(/([+-])/)
  const terms = []
  for (let i = 0; i < pieces.length; i += 2) {
    const part = pieces[i].trim()
    const scale = /\s*([*/])\s*(\d+(?:[.,]\d+)?)$/.exec(part)
    const token = scale ? part.slice(0, scale.index) : part
    if (/\s+(?:to|in|na)\s+|^[+-]|[a-z]{3}\s+[a-z]{3}$/i.test(token)) return null
    const term = single(token, to, true)
    if (!term || term.to !== to) return null
    if (scale) {
      const factor = Number(scale[2].replace(",", "."))
      if (scale[1] === "/" && !factor) return null
      term.amount *= scale[1] === "/" ? 1 / factor : factor
    }
    if (pieces[i - 1] === "-") term.amount *= -1
    terms.push(term)
  }
  if (!terms.length) return null
  return { from: terms[0].from, to, terms }
}

function validate(table) {
  if (!table || typeof table.date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(table.date)) return null
  const time = Date.parse(table.date + "T00:00:00Z")
  if (!Number.isFinite(time) || time > Date.now() || new Date(time).toISOString().slice(0, 10) !== table.date) return null
  const rates = table.rates
  if (!rates || rates.EUR !== 1 || !rates.CZK || !rates.USD) return null
  const names = Object.keys(rates)
  if (names.length !== codes.length) return null
  for (const name of names) {
    const rate = rates[name]
    if (!codes.includes(name) || !Number.isFinite(rate) || rate <= 0 || rate > 1e7) return null
  }
  return { date: table.date, rates }
}

function stale(date, now) {
  // Weekends and bank holidays often span several publication days.
  return now - Date.parse(date + "T00:00:00Z") >= 7 * 86400000
}

// Only extract the daily reference table; never interpret XML entities or markup.
function readFeed(xml) {
  if (xml.length > 32768 || !xml.trim().endsWith("</gesmes:Envelope>")) return null
  const day = /<Cube\s+time=['"]([\d-]+)['"]\s*>/.exec(xml)
  if (!day) return null
  const rates = { EUR: 1 }
  const row = /<Cube\s+currency=['"]([A-Z]{3})['"]\s+rate=['"]([\d.]+)['"]\s*\/>/g
  let match
  while ((match = row.exec(xml))) {
    const name = match[1]
    if (!codes.includes(name)) continue
    if (name in rates) return null
    rates[name] = Number(match[2])
  }
  return validate({ date: day[1], rates })
}

function convert(pair, table) {
  if (!table) return null
  const rate = table.rates[pair.to] / table.rates[pair.from]
  // Sum unrounded cross-rates; only round the final price.
  const value = pair.terms ? pair.terms.reduce((sum, term) =>
    sum + term.amount * (table.rates[pair.to] / table.rates[term.from]), 0) : pair.amount * rate
  if (!Number.isFinite(value)) return null
  const decimals = value !== 0 && Math.abs(value) < 0.01 ? 6 : 2
  return { value: Number(value.toFixed(decimals)), symbol: pair.to, rate: Number(rate.toPrecision(6)), decimals }
}
