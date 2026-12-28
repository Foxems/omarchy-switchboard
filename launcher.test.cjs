const assert = require("node:assert/strict")
const fs = require("node:fs")
const test = require("node:test")
const vm = require("node:vm")

function load(name) {
  const context = vm.createContext({})
  vm.runInContext(fs.readFileSync(`${__dirname}/${name}.js`, "utf8").replace(/^\.pragma library/, ""), context)
  return context
}

const { fit } = load("Placement")
const { search } = load("Search")
const labels = require("./i18n/cs.json")
const places = load("Places")
const pins = load("Pins")
const { arrange, groups, vertical } = load("Arrangement")
const plain = value => JSON.parse(JSON.stringify(value))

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
  assert.equal(lookup("edit")[0].entry, app.entry)
})

test("centered panels fit even with asymmetric reserved edges", () => {
  assert.equal(fit(2048, 608, 12), 608)
  assert.equal(fit(1152, 596, 12, 30, 0), 596)
  assert.equal(fit(480, 596, 12, 30, 0), 396)
  assert.equal(fit(480, 596, 12, 0, 30), 396)
  assert.equal(fit(0, 596, 12), 0)
})

test("every action has a label in each language", () => {
  for (const language of ["en", "cs"]) {
    const strings = require(`./i18n/${language}.json`)
    for (const row of search(">", [], [], new Map(), key => strings[key], true, true)) {
      assert.ok(row.title && strings[row.kind], `${language} ${row.power || row.command}`)
    }
  }
})

test("ending the session is never a bare command", () => {
  const lookup = q => search(q, [], [], new Map(), key => labels[key])
  for (const [query, power] of [["shutdown", "shutdown"], ["restart", "reboot"], ["> log out", "logout"], ["vypnout", "shutdown"]]) {
    const row = lookup(query).find(item => item.power)
    assert.equal(row.power, power)
    assert.equal(row.command, undefined)
  }
  assert.deepEqual(plain(lookup("zamknout")[0].command), ["omarchy-system-lock"])
})

test("typos are forgiven only when nothing matches", () => {
  const apps = ["Discord", "Text Editor", "Brave"].map(name => ({ entry: { id: name, name } }))
  const byId = new Map(apps.map(row => [row.entry.id, row]))
  const lookup = (q, found = []) => search(q, found, [], byId, key => require("./i18n/en.json")[key])
  assert.equal(lookup("wfi")[0].command[3], "omarchy.network")
  assert.equal(lookup("bluetoth")[0].command[3], "omarchy.bluetooth")
  assert.equal(lookup("disocrd")[0].entry.id, "Discord")
  assert.ok(lookup("disocrd").every(row => row.kind === "guess"))
  for (const query of ["zz", "qwerty", "xdiscord"]) assert.equal(lookup(query).length, 0, query)
  assert.ok(lookup("wifi").every(row => row.kind === "actions"))
  assert.equal(lookup("text", [apps[1]])[0].entry.id, "Text Editor")
})

test("result kinds stay together so each heading appears once", () => {
  const apps = Array.from({ length: 9 }, (unused, i) => ({ entry: { id: `s${i}`, name: `Sound ${i}` } }))
  const items = [{ key: "s0", windows: [{ toplevel: { title: "Sound check" }, workspaceId: 1 }] }]
  const kinds = Array.from(search("sound", apps, items, new Map(), key => labels[key]), row => row.kind)
  const order = kinds.filter((kind, i) => kind !== kinds[i - 1])
  assert.equal(new Set(order).size, order.length)
  assert.deepEqual(order, ["apps", "windows", "actions", "moreApps"])
})

test("pins keep old files readable and groups contiguous", () => {
  const web = "switchboard://https://omarchy.org"
  assert.deepEqual(plain(pins.validate(["a", { id: web, name: "Omarchy" }, "a"])), ["a", { id: web, name: "Omarchy" }])
  const mixed = pins.validate([{ id: "g1", group: "Games" }, "a", { id: "w1", group: "Work" }, { id: "g2", group: " Games " }])
  assert.deepEqual(plain(mixed.map(pins.idOf)), ["a", "g1", "g2", "w1"])
  const joined = pins.move(mixed, "a", "g2")
  assert.deepEqual(plain(joined.map(pins.idOf)), ["g1", "a", "g2", "w1"])
  assert.equal(pins.groupOf(joined[1]), "Games")
  assert.deepEqual(plain(pins.groupNames(pins.renameGroup(mixed, "Work", "Games"))), ["Games"])
  assert.deepEqual(plain(pins.renameGroup(mixed, "Work", "").slice(0, 2)), ["a", "w1"])
  assert.deepEqual(plain(pins.change(["a"], "a", { name: "No" })), ["a"])
  for (const bad of [{}, [1], [{ id: "" }], [{ id: "a", group: 3 }]]) assert.throws(() => pins.validate(bad))
})

test("arrow keys follow grouped rows on screen", () => {
  const layout = arrange(groups([{}, {}, {}, { group: "Games" }, { group: "Games" }]), 2, 100, 20)
  assert.deepEqual(plain(layout.slots.map(slot => [slot.col, slot.y])), [[0, 0], [1, 0], [0, 100], [0, 220], [1, 220]])
  assert.deepEqual(plain(layout.heads), [{ name: "Games", y: 200 }])
  assert.equal(layout.height, 320)
  assert.equal(vertical(layout.slots, 1, 1), 2)
  assert.equal(vertical(layout.slots, 2, 1), 3)
  assert.equal(vertical(layout.slots, 4, -1), 2)
  assert.equal(vertical(layout.slots, 4, 1), 4)
  assert.equal(vertical(layout.slots, 0, -1), 0)
})

test("arrow keys reach a short last row in an even grid", () => {
  const { gridVertical } = load("Arrangement")
  assert.equal(gridVertical(10, 4, 1, 1), 5)
  assert.equal(gridVertical(10, 4, 7, 1), 9)
  assert.equal(gridVertical(10, 4, 9, 1), 9)
  assert.equal(gridVertical(10, 4, 2, -1), 2)
  assert.equal(gridVertical(0, 4, 0, 1), 0)
})

test("quiet text and warnings stay readable in low-contrast themes", () => {
  const { quiet, share, ratio, mix } = load("Contrast")
  const color = hex => ({ r: parseInt(hex.slice(0, 2), 16) / 255, g: parseInt(hex.slice(2, 4), 16) / 255, b: parseInt(hex.slice(4), 16) / 255 })
  const black = color("000000")
  const white = color("ffffff")
  assert.equal(quiet(white, black), 0.6)
  assert.equal(share(white, white, black), 0)
  for (const [text, background] of [["4c4f69", "eff1f5"], ["575279", "faf4ed"], ["d3c6aa", "2d353b"]]) {
    const opacity = quiet(color(text), color(background))
    assert.ok(opacity > 0.6 && ratio(mix(color(background), color(text), opacity), color(background)) >= 4.5)
  }
  const back = color("222222")
  const text = color("d7c483")
  const red = color("685742")
  assert.ok(ratio(red, back) < 4.5)
  assert.ok(ratio(mix(red, text, share(red, text, back)), back) >= 4.5)
  assert.equal(quiet(back, back), 0.9)
})
