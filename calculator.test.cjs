const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

const source = fs.readFileSync(`${__dirname}/Calculator.js`, "utf8")
const { calculate, solve } = vm.runInNewContext(`${source}\n({calculate, solve})`)

test("transfer estimates distinguish bits, bytes and binary sizes", () => {
  assert.equal(solve("50 Mbps to MB/s").value, 6.25)
  assert.equal(solve("1 MiB/s to Mbps").value, 8.388608)
  assert.equal(solve("100 GB at 50 Mbps").value, "4 h 26 min 40 s")
  assert.equal(solve("1 GiB @ 2 MiB/s").value, "8 min 32 s")
  assert.equal(solve("500 MB při 12,5 MB/s").value, "40 s")
  assert.equal(solve("20 MB at 0 Mbps"), null)
})

test("VAT, percentage changes, frame budgets and logical resolution", () => {
  assert.equal(solve("1599 without 21% VAT").value, 1321.49)
  assert.equal(solve("1210 bez 21% DPH").value, 1000)
  assert.equal(solve("1000 s 21% DPH").value, 1210)
  assert.equal(solve("200 -> 150").value, -25)
  assert.equal(solve("0 -> 1"), null)
  assert.equal(solve("144 Hz to ms").value, 6.9444)
  assert.equal(solve("8 ms to fps").value, 125)
  assert.equal(solve("0 fps to ms"), null)
  assert.equal(solve("1920x1080 at 150%").value, "1280x720")
  assert.equal(solve("1920x1080 at 0%"), null)
})

test("developer formats keep their prefix, precision and input boundaries", () => {
  assert.equal(solve("2560x1440").value, "16:9")
  assert.equal(solve("1920:1200").value, "8:5")
  assert.equal(solve("1.25 rem to px").value, 20)
  assert.equal(solve("255 to hex").value, "0xFF")
  assert.equal(solve("0xff").value, "255")
  assert.equal(solve("0x10").value, "16")
  assert.equal(solve("0B1010 to binary").value, "0b1010")
  assert.equal(solve("rgb(233, 84, 56)").swatch, "#E95438")
  assert.equal(solve("#0f0").alternatives[1], "hsl(120, 100%, 50%)")
  assert.equal(solve("#fff").alternatives[0], "rgb(255, 255, 255)")
  for (const text of ["0:1", "0x", "9007199254740992 to hex", "rgb(256,0,0)", "#11", "2048"]) {
    assert.equal(solve(text), null, text)
  }
})

test("precedence, signs, percentage and decimal separators", () => {
  assert.equal(calculate("(48 + 12) * 1.21"), 72.6)
  assert.equal(calculate("240 * 15%"), 36)
  assert.equal(calculate("= -(-2 + 3,5)"), -1.5)
  assert.equal(calculate("18 / 3 / 2 + .5"), 3.5)
  assert.equal(calculate("0.1 + 0.2"), 0.3)
  assert.equal(calculate("2-2"), 0)
})

test("powers associate right, percentages distinguish rates from products", () => {
  assert.equal(calculate("2^3^2"), 512)
  assert.equal(calculate("-2^2"), -4)
  assert.equal(calculate("sqrt(9 + 16) * 2^-1"), 2.5)
  assert.equal(calculate("15% of 240"), 36)
  assert.equal(calculate("1200 - 15%"), 1020)
  assert.equal(calculate("100 + 5% + 5%"), 110.25)
  assert.equal(calculate("10 + 20 * 50%"), 20)
  for (const bad of ["sqrt(-1)", "2^", "2^1024", "sqrt9", "1/0", "123% of"]) {
    assert.equal(calculate(bad), null, bad)
  }
})

test("offline conversions validate dimensions and preserve target units", () => {
  for (const [input, expected, symbol] of [
    ["2.5 GiB to MiB", 2560, "MiB"], ["5 gb to mb", 5000, "MB"],
    ["32°F to °C", 0, "C"], ["= -40 c to f", -40, "F"], ["6 ft in cm", 182.88, "cm"],
    ["5400 seconds to hours", 1.5, "h"], ["1,5kg na g", 1500, "g"]
  ]) {
    const result = solve(input)
    assert.equal(result.value, expected, input)
    assert.equal(result.symbol, symbol)
  }
  for (const bad of ["2 kg to m", "5 in", "1 foo to bar", "GB to MiB", "1 B to s"]) {
    assert.equal(solve(bad), null, bad)
  }
})

test("app searches, malformed expressions and non-finite results stay out of the clipboard", () => {
  for (const text of ["", "2048", "1Password", "C++", "=1 2", "2(3)", "(5+1", "9/0", "1/(1/0)",
    "<img src='https://example.invalid'>", "=1; exit()", "1+".repeat(64) + "1"]) {
    assert.equal(calculate(text), null, text)
  }
})
