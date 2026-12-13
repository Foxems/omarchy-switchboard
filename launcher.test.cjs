const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

function load(name) {
  const context = vm.createContext({})
  vm.runInContext(fs.readFileSync(`${__dirname}/${name}.js`, "utf8"), context)
  return context
}

const { fit } = load("Placement")
const { search } = load("Search")
const labels = require("./i18n/cs.json")

test("window and action prefixes never leak unrelated matches", () => {
  const app = { entry: { id: "edit", name: "Editor" } }
  const items = [{ key: "edit", windows: [
    { toplevel: null },
    { toplevel: { title: "<b>Článek</b>" }, workspaceId: 2 }
  ] }]
  const lookup = q => search(q, [app], items, new Map([["edit", app]]), key => labels[key])
  assert.equal(lookup("@clanek edit").length, 1)
  assert.equal(lookup("@")[0].title, "<b>Článek</b>")
  assert.equal(lookup("@")[0].win.workspaceId, 2)
  assert.equal(lookup(">klavesove")[0].title, labels.shortcuts)
  assert.equal(lookup("wifi")[0].command[3], "omarchy.network")
  assert.equal(lookup(">shutdown").length, 0)
  assert.equal(lookup("edit")[0], app)
})

test("centered panels fit even with asymmetric reserved edges", () => {
  assert.equal(fit(2048, 608, 12), 608)
  assert.equal(fit(1152, 596, 12, 30, 0), 596)
  assert.equal(fit(480, 596, 12, 30, 0), 396)
  assert.equal(fit(480, 596, 12, 0, 30), 396)
  assert.equal(fit(0, 596, 12), 0)
})
