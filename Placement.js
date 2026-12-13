// Both the dock slot and the overlay use logical coordinates local to one output.
function place(screenWidth, screenHeight, preferredWidth, preferredHeight, gap, screen, reserved, slot) {
  const [left, top, right, bottom] = reserved || [0, 0, 0, 0]
  const availableWidth = Math.max(0, screenWidth - left - right - 2 * gap)
  const availableHeight = Math.max(0, screenHeight - top - bottom - 2 * gap)
  const width = Math.min(preferredWidth, availableWidth)
  const height = Math.min(preferredHeight, availableHeight)
  const minX = left + gap
  const minY = top + gap
  const maxX = minX + availableWidth - width
  const maxY = minY + availableHeight - height
  let x = (minX + maxX) / 2
  let y = (minY + maxY) / 2
  if (slot && screen && slot.screen === screen &&
      [slot.x, slot.y, slot.width, slot.height].every(Number.isFinite)) {
    if (slot.edge === "top" || slot.edge === "bottom") {
      x = slot.x + (slot.width - width) / 2
      y = slot.edge === "top" ? slot.y + slot.height + gap : slot.y - height - gap
    } else if (slot.edge === "left" || slot.edge === "right") {
      x = slot.edge === "left" ? slot.x + slot.width + gap : slot.x - width - gap
      y = slot.y + (slot.height - height) / 2
    }
  }
  return {
    x: Math.round(Math.max(minX, Math.min(x, maxX))),
    y: Math.round(Math.max(minY, Math.min(y, maxY))),
    width, height
  }
}
