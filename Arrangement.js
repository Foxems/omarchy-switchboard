// Positions pinned tiles in one grid whose groups each start on a new row under
// a heading. Slots are { col, row, y } so views and arrow keys agree on order.
function arrange(groups, columns, tileHeight, headHeight) {
  const slots = []
  const heads = []
  let row = 0
  let y = 0
  for (const group of groups) {
    if (!group.count) continue
    if (group.name) {
      heads.push({ name: group.name, y })
      y += headHeight
    }
    for (let i = 0; i < group.count; i++) {
      if (i && i % columns === 0) { row++; y += tileHeight }
      slots.push({ col: i % columns, row, y })
    }
    row++
    y += tileHeight
  }
  return { slots, heads, height: y }
}

// Up and down keep the column where they can, and land on the end of a shorter row.
function vertical(slots, index, step) {
  const from = slots[index]
  if (!from) return Math.max(0, Math.min(index, slots.length - 1))
  let best = index
  for (let i = 0; i < slots.length; i++) {
    if (slots[i].row === from.row + step && slots[i].col <= from.col) best = i
  }
  return best
}

// The same for one even grid. Down from a full row lands on the end of a short last one.
function gridVertical(count, columns, index, step) {
  const next = index + step * columns
  if (next < 0) return index
  if (next < count) return next
  const lastRow = Math.floor((count - 1) / columns) === Math.floor(index / columns)
  return !count || lastRow ? index : count - 1
}

// Consecutive pins that share a group name.
function groups(pins) {
  const result = []
  for (const pin of pins) {
    const last = result[result.length - 1]
    if (last && last.name === (pin.group || "")) last.count++
    else result.push({ name: pin.group || "", count: 1 })
  }
  return result
}
