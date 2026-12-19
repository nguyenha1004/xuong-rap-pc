extends Node
## Autoload "Game": dữ liệu linh kiện, trạng thái người chơi, luật tương thích,
## công thức hiệu năng và chấm điểm. Mọi màn hình đọc và ghi trạng thái qua đây.
##
## Gợi ý học: đây là nơi tốt nhất để bắt đầu đọc code. Hãy thử thêm một luật
## tương thích mới trong check() rồi chạy game xem cảnh báo hiện ra.

signal screen_requested(screen_name: String)
signal build_changed

const CAT_ORDER := ["cpu", "mobo", "ram", "gpu", "storage", "cooler", "psu", "case"]
const SAVE_PATH := "user://save.json"

var categories: Array = []        # [{id, name, full}]
var category_info: Dictionary = {}
var parts: Dictionary = {}        # "cpu" -> Array[Dictionary]
var missions: Array = []
var learn: Array = []

# --- Trạng thái người chơi ---
var mission: Dictionary = {}
var selected: Dictionary = {}     # "cpu" -> id linh kiện
var hard_mode := false
var answers: Dictionary = {}      # id bước -> {"wrong": [chỉ số], "done": bool}
var step_index := 0
var learn_id := "start"


func _ready() -> void:
	var p: Dictionary = _load_json("res://data/parts.json")
	categories = p.categories
	category_info = p.category_info
	parts = p.parts
	missions = _load_json("res://data/missions.json")
	learn = _load_json("res://data/learn.json")
	load_progress()


func _load_json(path: String) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if data == null:
		push_error("Không đọc được " + path)
	return data


func go(screen_name: String) -> void:
	screen_requested.emit(screen_name)


# ============================ Linh kiện & cấu hình ============================

func cat_name(cat: String) -> String:
	for c in categories:
		if c.id == cat:
			return c.name
	return cat


func find_part(cat: String, id: String) -> Variant:
	for p in parts.get(cat, []):
		if p.id == id:
			return p
	return null


## Trả về {"cpu": linh kiện hoặc null, ...} cho một bộ lựa chọn.
func build(sel: Dictionary = selected) -> Dictionary:
	var b := {}
	for c in CAT_ORDER:
		b[c] = find_part(c, sel[c]) if sel.has(c) else null
	return b


func is_complete(b: Dictionary) -> bool:
	for c in CAT_ORDER:
		if b[c] == null:
			return false
	return true


func total(b: Dictionary) -> int:
	var t := 0
	for c in CAT_ORDER:
		if b[c] != null:
			t += int(b[c].price)
	return t


func power_load(b: Dictionary) -> int:
	var w := 60.0
	if b.cpu: w += b.cpu.heat
	if b.gpu: w += b.gpu.tdp
	return int(round(w))


func select_part(cat: String, id: String) -> void:
	if selected.get(cat) == id:
		selected.erase(cat)
	else:
		selected[cat] = id
	answers.clear()
	step_index = 0
	save_progress()
	build_changed.emit()


func has_errors(b: Dictionary) -> bool:
	for i in check(b):
		if i.lvl == "err":
			return true
	return false


static func short_name(n: String) -> String:
	for prefix in ["NVIDIA GeForce ", "AMD Radeon ", "Intel ", "AMD "]:
		if n.begins_with(prefix):
			return n.substr(prefix.length())
	return n


# ============================ Kiểm tra tương thích ============================

## Trả về danh sách vấn đề: {lvl: "err"/"warn"/"info", cats: [...], msg, why}.
func check(b: Dictionary) -> Array:
	var out: Array = []
	var add := func(lvl: String, cats: Array, msg: String, why: String) -> void:
		out.append({"lvl": lvl, "cats": cats, "msg": msg, "why": why})
	var cpu = b.cpu
	var mobo = b.mobo
	var ram = b.ram
	var gpu = b.gpu
	var storage = b.storage
	var psu = b.psu
	var cooler = b.cooler
	var cs = b["case"]
	var has_gpu: bool = gpu != null and gpu.id != "none"

	if cpu and mobo and cpu.socket != mobo.socket:
		add.call("err", ["cpu", "mobo"], "CPU %s không cắm được vào main %s" % [cpu.socket, mobo.socket],
			"Socket là “ổ cắm” của CPU trên mainboard. CPU và main bắt buộc cùng socket.")
	if ram and mobo and ram.type != mobo.mem:
		add.call("err", ["ram", "mobo"], "RAM %s không vừa khe %s của main" % [ram.type, mobo.mem],
			"DDR4 và DDR5 có khấc ở vị trí khác nhau nên không cắm lẫn được. Loại RAM do mainboard quyết định.")
	if ram and mobo and ram.sticks > mobo.slots:
		add.call("err", ["ram", "mobo"], "Main chỉ có %d khe RAM" % int(mobo.slots),
			"Đếm số khe RAM trên main trước khi mua kit nhiều thanh.")
	if mobo and cs and not cs.forms.has(mobo.form):
		add.call("err", ["mobo", "case"], "Case không chứa được main %s" % ("Mini-ITX" if mobo.form == "ITX" else mobo.form),
			"Kích thước main: Mini-ITX < Micro-ATX < ATX < E-ATX. Case lớn chứa được main nhỏ, không có chiều ngược lại.")
	if has_gpu and cs and gpu.len > cs.gpuMax:
		add.call("err", ["gpu", "case"], "VGA dài %dmm, case chỉ chứa tối đa %dmm" % [int(gpu.len), int(cs.gpuMax)],
			"Luôn so chiều dài card (thông số của từng hãng) với “GPU clearance” của case.")
	if cooler and cs and cooler.type == "air" and cooler.height > cs.coolerMax:
		add.call("err", ["cooler", "case"], "Tản cao %dmm, case chỉ cho phép %dmm" % [int(cooler.height), int(cs.coolerMax)],
			"Tản quá cao sẽ không đóng được nắp hông case.")
	if psu and cs and cs.get("psu", "") == "SFX" and psu.get("form", "ATX") != "SFX":
		add.call("err", ["psu", "case"], "Case này chỉ lắp được nguồn SFX nhỏ gọn",
			"Case Mini-ITX nhỏ không có chỗ cho nguồn ATX tiêu chuẩn (150mm). Hãy chọn nguồn chuẩn SFX.")
	if psu and cs and psu.get("form", "ATX") == "SFX" and cs.get("psu", "") != "SFX":
		add.call("info", ["psu", "case"], "Nguồn SFX lắp vào case ATX cần ke chuyển (bracket)",
			"Nhiều nguồn SFX kèm sẵn ke chuyển. Nguồn ATX sẽ rẻ hơn nếu case đủ rộng.")
	if cooler and cs and cooler.type == "aio" and cooler.rad > cs.radMax:
		var m := ("Case chỉ hỗ trợ radiator tối đa %dmm, tản cần %dmm" % [int(cs.radMax), int(cooler.rad)]) if cs.radMax > 0 else "Case này không có chỗ lắp radiator tản nước"
		add.call("err", ["cooler", "case"], m,
			"Xem mục “Radiator support” của case: vị trí nóc/mặt trước hỗ trợ 240, 280 hay 360mm.")
	if cpu and gpu and not has_gpu and cpu.ig == 0:
		add.call("err", ["cpu", "gpu"], "%s không có iGPU và chưa có VGA rời: máy không xuất hình" % cpu.name,
			"Intel hậu tố F và một số Ryzen (như 5600) không có nhân đồ họa tích hợp. Phải mua VGA rời.")
	if psu and cpu and gpu:
		var watts := power_load(b)
		if psu.real < watts:
			add.call("err", ["psu"], "Nguồn thiếu công suất: cần khoảng %dW, nguồn thực tế chỉ ~%dW" % [watts, int(psu.real)],
				"Nguồn quá tải sẽ tự ngắt (sập nguồn khi chơi game), hoặc với nguồn kém có thể cháy.")
		elif psu.real < watts * 1.25:
			add.call("warn", ["psu"], "Nguồn chạy sát tải (~%d%%)" % roundi(watts * 100.0 / psu.real),
				"Nên chọn nguồn dư 25–40% để chạy mát, êm và chịu được xung điện đột biến của VGA.")
	if psu and has_gpu:
		var need: int = (0 if psu.atx3 else ceili(gpu.tdp / 150.0)) if gpu.hpwr else int(gpu.pin8)
		if need > psu.pin8:
			add.call("err", ["psu", "gpu"], "Nguồn chỉ có %d đầu PCIe 8-pin, VGA cần %d" % [int(psu.pin8), need],
				"Không dùng đầu chuyển Molex sang PCIe. Nguồn thiếu đầu cắm thường cũng không đủ khỏe cho VGA đó.")
		elif gpu.hpwr and not psu.atx3:
			add.call("warn", ["psu", "gpu"], "VGA dùng đầu 12V-2x6 nhưng nguồn không phải ATX 3.x",
				"Vẫn chạy được bằng cáp chuyển đi kèm card, nhưng nguồn ATX 3.1 có dây 12V-2x6 nguyên bản gọn và an toàn hơn.")
	if psu and psu.tier == "D":
		add.call("warn", ["psu"], "Nguồn không thương hiệu: rủi ro cháy nổ",
			"Nguồn kém có thể kéo theo hỏng toàn bộ linh kiện. Đây là linh kiện không nên tiết kiệm.")
	if cpu and mobo and cpu.socket == mobo.socket and cpu.heat > mobo.vrm:
		add.call("warn", ["cpu", "mobo"], "VRM của main %s yếu so với %s" % [mobo.chipset, cpu.name],
			"VRM là mạch cấp điện cho CPU. VRM yếu sẽ quá nóng và hạ xung CPU khi chạy nặng.")
	if cpu and mobo and cpu.socket == mobo.socket and cpu.oc and not mobo.oc and cpu.name.contains("K"):
		add.call("info", ["cpu", "mobo"], "CPU dòng K ép xung được, nhưng main %s thì không" % mobo.chipset,
			"Với Intel, chỉ chipset Z cho phép ép xung CPU. Nếu không định ép xung, bản không K rẻ hơn.")
	if cpu and cooler and cooler.cap < cpu.heat:
		add.call("warn", ["cooler", "cpu"], "Tản nhiệt yếu: chịu ~%dW, CPU tỏa tới ~%dW" % [int(cooler.cap), int(cpu.heat)],
			"CPU sẽ chạm 95–100°C và tự giảm xung (throttle), mất hiệu năng.")
	if ram and ram.sticks == 1:
		add.call("warn", ["ram"], "RAM 1 thanh chạy kênh đơn (single-channel)",
			"Hai thanh chạy song song gấp đôi băng thông. Với iGPU, kênh đơn có thể mất tới 30% FPS.")
	if ram and ram.sticks == 4 and ram.type == "DDR5":
		add.call("warn", ["ram"], "4 thanh DDR5 thường không chạy được bus quảng cáo",
			"4 thanh tải nặng bộ điều khiển bộ nhớ của CPU. Thường phải hạ bus xuống 4800–5200 MT/s.")
	if ram and ram.size < 16:
		add.call("warn", ["ram"], "RAM 8GB không còn đủ cho Windows 11",
			"Riêng Windows và trình duyệt đã dùng 6–8GB. Máy sẽ phải dùng ổ cứng thay RAM nên rất giật.")
	if storage and storage.kind == "hdd":
		add.call("warn", ["storage"], "Cài Windows trên HDD sẽ rất chậm",
			"SSD giá đã rẻ. Dùng SSD cho Windows và phần mềm, HDD chỉ nên làm ổ phụ lưu trữ.")
	if storage and storage.get("gen5", false) and mobo and not mobo.g5:
		add.call("info", ["storage", "mobo"], "Main không có khe M.2 Gen5: SSD sẽ chạy ở tốc độ Gen4",
			"Ổ vẫn hoạt động bình thường nhưng bạn trả tiền cho tốc độ không dùng được.")
	if cs and cs.airflow == "low" and cpu and gpu and cpu.heat + gpu.tdp > 350:
		add.call("warn", ["case"], "Case bí gió so với cấu hình tỏa nhiệt cao",
			"Mặt trước kín hoặc case quá nhỏ khiến VGA và CPU nóng hơn 5–15°C, quạt kêu to và có thể giảm xung.")
	if cs and cs.fans == 0:
		add.call("info", ["case"], "Case không kèm quạt, cần mua thêm ít nhất 2–3 quạt",
			"Không có quạt case, khí nóng bị nhốt bên trong.")
	if cpu and has_gpu and cpu.gaming * 1.75 < gpu.score * 1.1 * 0.85:
		add.call("warn", ["cpu", "gpu"], "CPU %s sẽ nghẽn VGA %s" % [short_name(cpu.name), short_name(gpu.name)],
			"VGA phải chờ CPU chuẩn bị khung hình, nên bạn không dùng hết sức mạnh VGA đã mua.")
	if has_gpu and not gpu.hpwr and gpu.pin8 == 0:
		add.call("info", ["gpu"], "%s không cần dây nguồn phụ" % short_name(gpu.name),
			"Card dưới 75W lấy điện hoàn toàn từ khe PCIe.")
	if has_gpu and gpu.len >= 320:
		add.call("info", ["gpu"], "Card to và nặng: nên dùng giá đỡ chống võng",
			"Card nặng trên 1,5kg lâu ngày có thể làm cong khe PCIe.")
	return out


# ============================ Hiệu năng ước tính ============================

func perf(b: Dictionary) -> Dictionary:
	var cpu = b.cpu
	var ram = b.ram
	var gpu = b.gpu
	var cooler = b.cooler
	var cs = b["case"]
	var ig: bool = gpu.id == "none"
	var g: float = cpu.ig if ig else gpu.score
	var vram: float = 2.0 if ig else gpu.vram
	if ig and ram.sticks < 2:
		g *= 0.7
	var ram_pen := (0.88 if ram.sticks < 2 else 1.0) * (0.85 if ram.size < 16 else 1.0)
	var heat: float = cpu.heat * (1.1 if cs and cs.airflow == "low" else 1.0)
	var cap: float = cooler.cap * (1.05 if cs and cs.airflow == "high" else 1.0)
	var thr := 1.0 if cap >= heat else maxf(0.72, cap / heat)
	var temp := mini(100, roundi(32 + 58 * (heat / cap) * (0.9 if cap >= heat else 1.15)))
	var g_thr := 0.94 if cs and cs.airflow == "low" and gpu.tdp > 250 else 1.0
	var cpu_g: float = cpu.gaming * thr * ram_pen
	var vm := {
		1080: 0.6 if vram < 6 else 1.0,
		1440: 0.5 if vram < 6 else (0.88 if vram < 10 else 1.0),
		2160: 0.4 if vram < 6 else (0.75 if vram < 12 else (0.9 if vram < 16 else 1.0)),
	}
	var aaa := func(rm: float, r: int) -> int:
		return roundi(minf(g * rm * vm[r] * g_thr, cpu_g * 1.75))
	return {
		"aaa1080": aaa.call(1.55, 1080), "aaa1440": aaa.call(1.1, 1440), "aaa4k": aaa.call(0.6, 2160),
		"es": roundi(minf(g * 4.5 * g_thr, cpu_g * 3.4)),
		"multi": roundi(cpu.multi * thr), "temp": temp, "thr": thr, "load": power_load(b),
		"cpu_cap": roundi(cpu_g * 1.75), "gpu1440": roundi(g * 1.1 * vm[1440] * g_thr),
	}


# ============================ Mục tiêu nhiệm vụ ============================

func goal_test(id: String, b: Dictionary, p: Dictionary, t: int) -> bool:
	match id:
		"budget": return t <= mission.budget
		"ram16": return b.ram.size >= 16 and b.ram.sticks >= 2
		"ram32": return b.ram.size >= 32
		"ram64": return b.ram.size >= 64
		"ssd": return b.storage.kind != "hdd"
		"display": return b.gpu.id != "none" or b.cpu.ig > 0
		"goodpsu": return b.psu.tier != "D"
		"es200": return p.es >= 200
		"aaa60": return p.aaa1080 >= 60
		"aaa1440": return p.aaa1440 >= 90
		"vram12": return b.gpu.vram >= 12
		"temp85": return p.temp < 85
		"headroom": return b.psu.real >= p.load * 1.25
		"multi85": return p.multi >= 85
		"gpucr": return b.gpu.vram >= 16 and b.gpu.score >= 62
		"ssd2t": return b.storage.kind == "nvme" and b.storage.size >= 2000
	return false


func goal_value(id: String, b: Dictionary, p: Dictionary, t: int) -> String:
	match id:
		"budget": return million(t)
		"ram16": return "%dGB · %d thanh" % [b.ram.size, b.ram.sticks]
		"ram32", "ram64": return "%dGB" % b.ram.size
		"ssd": return "HDD" if b.storage.kind == "hdd" else "SSD"
		"display": return "VGA rời" if b.gpu.id != "none" else ("iGPU" if b.cpu.ig > 0 else "Không")
		"goodpsu": return b.psu.eff
		"es200": return "%d FPS" % p.es
		"aaa60": return "%d FPS" % p.aaa1080
		"aaa1440": return "%d FPS" % p.aaa1440
		"vram12", "gpucr": return ("%dGB" % b.gpu.vram) if b.gpu.vram > 0 else "iGPU"
		"temp85": return "%d°C" % p.temp
		"headroom": return "%d%% tải" % roundi(p.load * 100.0 / b.psu.real)
		"multi85": return "%d/100" % p.multi
		"ssd2t": return cap_size(b.storage.size)
	return ""


# ============================ Chấm điểm ============================

func score() -> Dictionary:
	var b := build()
	var p := perf(b)
	var issues := check(b)
	var t := total(b)
	var steps := StepBuilder.build(b)
	var warns := issues.filter(func(i): return i.lvl == "warn").size()
	var compat := maxi(0, 25 - warns * 4)
	var goals: Array = []
	for i in mission.goals.size():
		var gid: String = mission.goals[i]
		goals.append({"label": mission.goal_labels[i], "ok": goal_test(gid, b, p, t), "val": goal_value(gid, b, p, t)})
	var met := goals.filter(func(x): return x.ok).size()
	var goal_pts := roundi(met * 35.0 / goals.size())
	var budget_pts := 10 if mission.budget == null or t <= mission.budget else 0
	var asm := 0.0
	var mistakes: Array = []
	for st in steps:
		var a = answers.get(st.id)
		if a and a.done:
			asm += 1.0 if a.wrong.is_empty() else (0.5 if a.wrong.size() == 1 else 0.0)
		if a and not a.wrong.is_empty():
			var fbs: Array = []
			for w in a.wrong:
				fbs.append(st.opts[w].fb)
			mistakes.append({"title": st.title, "fb": " ".join(fbs)})
	var asm_pts := roundi(asm / steps.size() * 30.0)
	var bonus := 5 if hard_mode else 0
	var total_pts := mini(100, compat + goal_pts + budget_pts + asm_pts + bonus)
	var grade := "S" if total_pts >= 90 else ("A" if total_pts >= 80 else ("B" if total_pts >= 65 else ("C" if total_pts >= 50 else "D")))
	return {"b": b, "p": p, "issues": issues, "total": t, "goals": goals, "compat": compat, "goal_pts": goal_pts,
		"budget_pts": budget_pts, "asm_pts": asm_pts, "bonus": bonus, "points": total_pts, "grade": grade,
		"mistakes": mistakes}


# ============================ Định dạng số ============================

static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out + "₫"


static func million(n: float) -> String:
	var v := snappedf(n / 1e6, 0.1)
	var s := str(v).replace(".", ",")
	if s.ends_with(",0"):
		s = s.substr(0, s.length() - 2)
	return s + " triệu"


static func cap_size(gb: float) -> String:
	return ("%sTB" % str(gb / 1000.0).trim_suffix(".0")) if gb >= 1000 else ("%dGB" % gb)


# ============================ Lưu tiến trình ============================

func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"mission": mission.get("id", ""), "selected": selected, "hard": hard_mode}))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	for m in missions:
		if m.id == d.get("mission", ""):
			mission = m
	selected = d.get("selected", {})
	hard_mode = d.get("hard", false)


func start_mission(m: Dictionary) -> void:
	if mission.get("id", "") != m.id:
		selected.clear()
		answers.clear()
		step_index = 0
	mission = m
	save_progress()
	go("picker")
