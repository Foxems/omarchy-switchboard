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
const places = load("Places")

test("Reel appears only while registered and leaves the stock wallpaper action first", () => {
  const lookup = (q, live) => search(q, [], [], new Map(), key => labels[key], false, live)
  assert.equal(lookup("> reel", false).length, 0)
  assert.equal(lookup("> reel", true)[0].command.join(" "), "omarchy-shell foxems.wallpaper-reel open")
  assert.equal(lookup("> wallpaper", true)[0].command[3], "omarchy.image-picker")
})

test("gallery links use fixed addresses and rank below the built-in theme picker", () => {
  const lookup = q => search(q, [], [], new Map(), key => labels[key])
  assert.equal(lookup("> plugins")[0].command.join(" "), "omarchy-launch-browser https://plugins.omarchy.org/")
  assert.deepEqual(Array.from(lookup("> themes"), row => row.command[0]), ["omarchy-shell", "omarchy-launch-browser"])
})

test("task filters stay out of shell arguments and need a registered widget", () => {
  const lookup = live => search("> tasks <test>; foo", [], [], new Map(), key => labels[key], live)
  assert.equal(lookup(false).length, 0)
  assert.equal(lookup(true)[0].command.join(" "), "omarchy-shell shell summon foxems.taskline {}")
})

test("folder and web pins round-trip without becoming commands", () => {
  const path = "/media/Test drive/Český projekt; $5"
  const row = places.fromInput("file://" + encodeURI(path), "/home/test")
  assert.equal(places.fromPin(row.entry.id).entry.target, path)
  assert.equal(places.fromInput("~/Downloads/", "/home/test").entry.target, "/home/test/Downloads")
  assert.equal(places.fromInput("https://omarchy.org/manual/").title, "omarchy.org")
  for (const text of ["https://example.com@bad.org/", "https://example.com\\x", "javascript:alert(1)", "file://other/a", "file:///%GG", "/a\nb"]) {
    assert.equal(places.fromInput(text, "/home/test"), null)
  }
})

test("the devices view ignores system mounts and handles untrusted labels", () => {
  const rows = places.drives(JSON.stringify({ blockdevices: [
    { mountpoint: "/boot" }, { mountpoint: "/run/media/test/USB", label: "<img>", fsavail: 25e9 },
    { mountpoint: "[SWAP]" }, { mountpoint: null }
  ] }))
  assert.equal(rows.length, 1)
  assert.equal(rows[0].title, "<img>")
  assert.equal(rows[0].free, 25)
})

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
