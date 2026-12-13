const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

function load(name) {
  const context = vm.createContext({})
  vm.runInContext(fs.readFileSync(`${__dirname}/${name}.js`, "utf8"), context)
  return context
}

const { place } = load("Placement")
test("each dock edge clears the button and stays inside the work area", () => {
  function at(edge, x, y, screen = "A") {
    const slot = { screen, edge, x, y, width: 60, height: 60 }
    const rect = place(1200, 800, 500, 400, 10, "A", [0, 40, 0, 0], slot)
    return [rect.x, rect.y]
  }
  assert.deepEqual(at("bottom", 270, 740), [50, 330])
  assert.deepEqual(at("top", 15, 40), [10, 110])
  assert.deepEqual(at("left", 0, 140), [70, 50])
  assert.deepEqual(at("right", 1140, 690), [630, 390])
  assert.deepEqual(at("left", 0, 140, "B"), [350, 220])
  const small = place(400, 400, 516, 506, 10, "A", [0, 28, 0, 0])
  assert.deepEqual([small.width, small.height], [380, 352])
})
