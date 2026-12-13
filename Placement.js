// Reserve equal space on both sides so a bar never shifts the screen center.
function fit(extent, preferred, gap, start, end) {
  const margin = gap + Math.max(start || 0, end || 0)
  return Math.max(0, Math.min(preferred, extent - 2 * margin))
}
