const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

const source = fs.readFileSync(`${__dirname}/Currency.js`, "utf8")
const { parse, convert, readFeed, validate, stale, codes } = vm.runInNewContext(`${source}\n({parse, convert, readFeed, validate, stale, codes})`)
const rates = { USD: 1.25, CZK: 25, GBP: 0.8 }
const xml = `<gesmes:Envelope><Cube time='2025-01-03'>${codes.filter(code => code !== "EUR").map(code =>
  `<Cube currency='${code}' rate='${rates[code] || 10}'/>`).join("")}</Cube></gesmes:Envelope>`

test("ECB cross-rates work with symbols, decimal commas, shorthand and Czech queries", () => {
  const table = readFeed(xml)
  assert.equal(convert(parse("$10", "CZK"), table).value, 200)
  assert.equal(convert(parse("12,5 Kč na USD"), table).value, 0.63)
  assert.equal(convert(parse("100 GBP to EUR"), table).value, 125)
  assert.equal(convert(parse("€20 usd"), table).value, 25)
  assert.equal(convert(parse("50 usd czk"), null), null)
  assert.equal(convert(parse("50 usd sgd"), table).value, 400)
  for (const text of ["2048", "2 GB to MB", "100 EUR to BTC", "USD", "10 USD to USD", "5 USD;echo"]) {
    assert.equal(parse(text, "CZK"), null, text)
  }
})

test("subscriptions and mixed currency totals round once at the end", () => {
  const table = readFeed(xml)
  const price = text => convert(parse(text, "CZK"), table).value
  assert.equal(price("€49.99 * 12"), 14997)
  assert.equal(price("100 USD + 20 EUR to CZK"), 2500)
  assert.equal(price("€1 - $0,25 to GBP"), 0.64)
  assert.equal(price("100 Kč / 3 na EUR"), 1.33)
  assert.equal(price("0.1 CZK + 0.1 CZK to EUR"), 0.008)
  assert.equal(price("0.4 CZK + 0.4 CZK to EUR"), 0.03)
  for (const text of ["$3 / 0", "€20 +", "100 USD + 5", "1+2", "$1 + $1 to BTC"]) {
    assert.equal(parse(text, "CZK"), null, text)
  }
})

test("bad snapshots never replace cached reference rates", () => {
  const table = readFeed(xml)
  assert.equal(table.date, "2025-01-03")
  assert.equal(stale(table.date, Date.parse("2025-01-06")), false)
  assert.equal(stale(table.date, Date.parse("2025-01-10")), true)
  assert.equal(readFeed(xml.replace("SGD", "ZZZ")), null)
  assert.equal(validate(JSON.parse(JSON.stringify(table))).rates.CZK, 25)
  assert.equal(validate({ ...table, date: "2025-02-30" }), null)
  assert.equal(validate({ ...table, rates: { ...table.rates, USD: "1.25" } }), null)
  assert.equal(readFeed(xml.replace("rate='25'", "rate='0'")), null)
  assert.equal(readFeed(xml.replace("GBP", "USD")), null)
  assert.equal(readFeed(xml.slice(0, -1)), null)
  assert.equal(readFeed(" ".repeat(32768) + xml), null)
})
