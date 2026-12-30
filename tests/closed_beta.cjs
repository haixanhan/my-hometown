// In-memory fixtures only. Run with node tests/closed_beta.cjs.
const assert = require("node:assert/strict")
const {parse, score, emptyGroup} = require("../docs/ui/closed_beta.js")
const data = emptyGroup()
const rows = data.players
const summary = () => score(rows)
assert.equal(summary().n, 0)
for (const p of rows) Object.assign(p, {goal:"Có", exit:"Có", board:"Tự đọc", seconds:"300"})
assert.equal(summary().board, 5)
rows[0].seconds = ""
assert.equal(summary().n, 4)
rows[0].seconds = "301"
rows[1].goal = "Không"
assert.equal(summary().result, "Đạt ba tiêu chí làm quen")
rows[2].exit = "Không"
assert.match(summary().result, /Cần sửa/)
rows[2].exit = "Có"
rows[2].board = "Gặp Cô Lan / Bà Sáu trước"
assert.equal(summary().board, 3)
assert.match(summary().result, /Cần sửa/)
rows[0].seconds = "0"
rows[2].board = "Có trợ giúp"
assert.equal(summary().board, 4)
rows[3].goal = "Không"
assert.match(summary().result, /Cần sửa/)
assert.deepEqual(parse(JSON.stringify(data)), data)
for (const bad of [{...data, build:"RC2"}, {...data, players:rows.slice(1)}])
  assert.throws(() => parse(JSON.stringify(bad)))
for (const bad of [{id:"P04"}, {goal:"ok"}, {seconds:"-1"}, {start:null}, {unknown:true}]) {
  const copy = structuredClone(data)
  Object.assign(copy.players[0], bad)
  assert.throws(() => parse(JSON.stringify(copy)))
}
console.log("D10 survey failures: 0")
