const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

const source = fs.readFileSync(`${__dirname}/Calculator.js`, "utf8")
const calculate = vm.runInNewContext(`${source}\ncalculate`)

test("precedence, signs, percentage and decimal separators", () => {
  assert.equal(calculate("(48 + 12) * 1.21"), 72.6)
  assert.equal(calculate("240 * 15%"), 36)
  assert.equal(calculate("= -(-2 + 3,5)"), -1.5)
  assert.equal(calculate("18 / 3 / 2 + .5"), 3.5)
  assert.equal(calculate("0.1 + 0.2"), 0.3)
  assert.equal(calculate("2-2"), 0)
})

test("app searches, malformed expressions and non-finite results stay out of the clipboard", () => {
  for (const text of ["", "2048", "1Password", "C++", "=1 2", "2(3)", "(5+1", "9/0", "1/(1/0)",
    "<img src='https://example.invalid'>", "=1; exit()", "1+".repeat(64) + "1"]) {
    assert.equal(calculate(text), null, text)
  }
})
