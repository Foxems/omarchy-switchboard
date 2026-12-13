const codes = "EUR USD JPY CZK DKK GBP HUF PLN RON SEK CHF ISK NOK TRY AUD BRL CAD CNY HKD IDR ILS INR KRW MXN MYR NZD PHP SGD THB ZAR".split(" ")
const symbols = new Map([["$", "USD"], ["€", "EUR"], ["£", "GBP"], ["KČ", "CZK"], ["¥", "JPY"]])

function code(token) {
  const upper = token.toUpperCase()
  return symbols.get(upper) || (codes.includes(upper) ? upper : "")
}

function parse(input, home) {
  if (input.length > 128) return null
  const match = /^=?\s*([$€£¥])?\s*([+-]?(?:\d+[.,]?\d*|[.,]\d+))\s*([a-z]{3}|kč|[$€£¥])?(?:\s+(?:(?:to|in|na)\s+)?([a-z]{3}|kč|[$€£¥]))?$/i.exec(input.trim())
  if (!match) return null
  const from = code(match[1] || match[3] || "")
  const target = match[1] && match[3] ? match[3] : match[4]
  if (!from || (match[1] && match[3] && match[4])) return null
  const to = target ? code(target) : home
  if (!to || from === to || !codes.includes(to)) return null
  return { amount: Number(match[2].replace(",", ".")), from, to }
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
  const value = pair.amount * rate
  if (!Number.isFinite(value)) return null
  const decimals = value !== 0 && Math.abs(value) < 0.01 ? 6 : 2
  return { value: Number(value.toFixed(decimals)), symbol: pair.to, rate: Number(rate.toPrecision(6)), decimals }
}
