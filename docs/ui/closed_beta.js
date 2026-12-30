"use strict"
const build = "9EEBF5C70FBA4D1AA38B76BB3E53298B20B35A784A511FBC41232B57C577946D"
const yesNo = ["Có", "Không"]
const fields = {
  first: {
    device: ["Máy, độ phân giải, cỡ chữ"],
    input: ["Điều khiển", ["Bàn phím", "Tay cầm thật", "Cả hai"]],
    experience: ["Mức quen với RPG"],
    action: ["Việc đầu tiên"],
    board: ["Bảng chào", ["Tự đọc", "Có trợ giúp", "Không đọc", "Gặp Cô Lan / Bà Sáu trước"]],
    seconds: ["Giây đến lúc đọc", "number"],
    goal: ["Tự tìm đích kế tiếp", yesNo],
    exit: ["Tự thoát bảng", yesNo],
    mistakes: ["E/A nhầm", "number"],
    journals: ["Mở sai sổ", "number"],
    route: ["Bảng việc làm, bản đồ và đường đi", "textarea"],
    help: ["Gợi ý và thời điểm", "textarea"]
  },
  after: {
    quote: ["Lời người chơi", "textarea"],
    map: ["Tìm đích và quay lại", yesNo],
    buy: ["Mua được món đồ", yesNo],
    resume: ["Lưu và Tiếp tục thành công", yesNo],
    notes: ["Thời gian, số lần quay lui, lỗi và cách lặp lại", "textarea"]
  },
  ab: {
    aTime: ["A · giây", "number"], aErrors: ["A · lỗi", "number"],
    bTime: ["B · giây", "number"], bErrors: ["B · lỗi", "number"],
    preference: ["Mẫu ưa thích và lý do", "textarea"]
  }
}
const definitions = Object.assign({}, ...Object.values(fields))
function emptyGroup() {
  return {build, players: Array.from({length:5}, (_, i) => ({
    id:"P0" + (i+1), order:i%2 ? "B → A" : "A → B", start:0,
    ...Object.fromEntries(Object.keys(definitions).map(k => [k, ""]))
  }))}
}
function valid(value, type) {
  if (typeof value !== "string" || value.length > 4000) return false
  if (!value) return true
  if (Array.isArray(type)) return type.includes(value)
  return type !== "number" || /^\d{1,6}$/.test(value)
}
function parse(text) {
  const data = JSON.parse(text)
  const template = emptyGroup()
  if (data?.build !== build || Object.keys(data).length !== 2 ||
      !Array.isArray(data.players) || data.players.length !== 5) throw Error("build")
  data.players.forEach((p,i) => {
    const expected = template.players[i]
    if (p.id !== expected.id || p.order !== expected.order ||
        Object.keys(p).length !== Object.keys(expected).length ||
        !Number.isSafeInteger(p.start) || p.start < 0 || p.start > Date.now() ||
        !Object.entries(definitions).every(([k,f]) => valid(p[k], f[1]))) throw Error("record")
  })
  return data
}
function score(players) {
  const ready = players.filter(p => p.board && p.goal && p.exit &&
    (p.board !== "Tự đọc" || (p.seconds && valid(p.seconds, "number"))))
  const board = ready.filter(p => p.board === "Tự đọc" && Number(p.seconds) <= 300).length
  const goal = ready.filter(p => p.goal === "Có").length
  const exit = ready.filter(p => p.exit === "Có").length
  const result = ready.length < 5 ? "Chờ đủ 5 lượt" :
    board >= 4 && goal >= 4 && exit === 5 ? "Đạt ba tiêu chí làm quen" : "Cần sửa và thử với nhóm mới"
  return {n:ready.length, board, goal, exit, result}
}
if (typeof document === "undefined") module.exports = {emptyGroup, parse, score}
else {
  const el = id => document.getElementById(id)
  const key = "phosurvey-" + build
  let group = emptyGroup(), index = 0
  const current = () => group.players[index]
  try {
    const stored = localStorage.getItem(key)
    if (stored) group = parse(stored)
  } catch {
    el("storage").textContent = "Không đọc được bản lưu. Hãy xuất JSON sau mỗi lượt."
  }
  function summary() {
    const s = score(group.players)
    el("status").textContent = s.result + " · " + s.n + "/5 lượt đủ ba chỉ số"
    el("counts").textContent = "Tự đọc trong 300 giây " + s.board + "/5 (cần 4)  ·  Tìm đích " +
      s.goal + "/5 (cần 4)  ·  Thoát bảng " + s.exit + "/5 (cần 5)"
  }
  function save() {
    summary()
    try {
      localStorage.setItem(key, JSON.stringify(group))
      el("storage").textContent = "Đã lưu trên trình duyệt này. Xuất JSON để sao lưu trước khi chuyển máy."
    } catch {
      el("storage").textContent = "Chỉ lưu trong phiên này. Hãy xuất JSON trước khi đóng."
    }
  }
  for (const [section, items] of Object.entries(fields)) {
    for (const [id, [title, type]] of Object.entries(items)) {
      const label = document.createElement("label")
      label.textContent = title
      const field = document.createElement(Array.isArray(type) ? "select" : type === "textarea" ? type : "input")
      field.id = id
      if (Array.isArray(type)) {
        field.add(new Option("Chưa ghi", ""))
        type.forEach(v => field.add(new Option(v, v)))
      } else {
        field.maxLength = type === "number" ? 6 : 4000
        if (type === "number") field.inputMode = "numeric"
      }
      field.oninput = () => {
        if (!valid(field.value, type)) {
          field.value = current()[id]
          return
        }
        current()[id] = field.value
        save()
      }
      label.append(field)
      el(section).append(label)
    }
  }
  const elapsed = () => current().start ? Math.max(0, Date.now()-current().start) : 0
  function tick() {
    const t = Math.floor(elapsed()/1000)
    el("timer").textContent = [Math.floor(t/60), t%60].map(v => String(v).padStart(2,"0")).join(":")
    el("start").disabled = !!current().start
    el("stamp").disabled = !current().start || !!current().seconds || t >= 900
    el("cue").textContent = t >= 900 ? "Đã hết 15 phút. Chuyển sang phỏng vấn." :
      t >= 300 ? "Đã qua mốc 5 phút. Tiếp tục quan sát." : ""
  }
  const tabs = group.players.map((p,i) => {
    const button = document.createElement("button")
    button.textContent = p.id
    button.onclick = () => show(i)
    document.querySelector("nav").append(button)
    return button
  })
  function show(i) {
    index = i
    tabs.forEach((b,j) => b.setAttribute("aria-pressed", String(i === j)))
    el("heading").textContent = current().id + " · 15 phút đầu"
    el("order").textContent = current().order
    for (const id of Object.keys(definitions)) el(id).value = current()[id]
    tick()
    summary()
  }
  el("start").onclick = () => { current().start = Date.now(); tick(); save() }
  el("stamp").onclick = () => {
    el("seconds").value = current().seconds = String(Math.ceil(elapsed()/1000))
    tick()
    save()
  }
  el("download").onclick = () => {
    const a = document.createElement("a")
    a.href = URL.createObjectURL(new Blob([JSON.stringify(group,null,2)], {type:"application/json"}))
    a.download = "D10-9EEBF5C7.json"
    a.click()
    setTimeout(() => URL.revokeObjectURL(a.href), 10000)
  }
  el("upload").onclick = () => el("file").click()
  el("file").onchange = async e => {
    const file = e.target.files[0]
    if (!file) return
    e.target.value = ""
    try {
      const data = parse(await file.text())
      if (confirm("Thay toàn bộ năm phiếu hiện tại bằng dữ liệu trong tệp?")) {
        group = data
        show(0)
        save()
      }
    } catch { alert("Tệp không đúng cấu trúc hoặc thuộc bản thử khác.") }
  }
  show(0)
  setInterval(tick, 500)
}
