extends Control
## Màn hình chọn linh kiện: tab nhóm, bộ lọc, danh sách thẻ, bảng tóm tắt bên phải.

var main
var cat := "cpu"
var query := ""
var group := ""
var sort_mode := 0          # 0: giá tăng, 1: giá giảm, 2: hiệu năng
var compat_only := false

var tabs_box: HBoxContainer
var intro_box: VBoxContainer
var groups_box: HFlowContainer
var list_box: VBoxContainer
var count_label: Label
var aside_box: VBoxContainer
var sort_btn: OptionButton
var list_scroll: ScrollContainer

const PERF_LABEL := {"cpu": "Hiệu năng cao trước", "mobo": "Cao cấp trước", "ram": "Dung lượng lớn trước", "gpu": "Hiệu năng cao trước",
	"storage": "Nhanh nhất trước", "cooler": "Tản mạnh nhất trước", "psu": "Công suất lớn trước", "case": "Rộng, thoáng trước"}


func _ready() -> void:
	main.world.visible = false
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var outer := UI.vbox(12)
	var m := UI.margin(outer, 24, 16, 24, 16)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)

	# Thanh trên
	var top := UI.hbox(12)
	var back := UI.button("‹ Đơn hàng", false, true)
	back.pressed.connect(func(): Game.go("mission"))
	top.add_child(back)
	var title := UI.vbox(0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(UI.eyebrow(Game.mission.client))
	title.add_child(UI.heading(Game.mission.title, 22))
	top.add_child(title)
	var learn := UI.button("Kiến thức", false, true)
	learn.pressed.connect(func(): Game.learn_id = cat; Game.go("learn"))
	top.add_child(learn)
	outer.add_child(top)

	tabs_box = UI.hbox(6)
	outer.add_child(tabs_box)

	var body := UI.hbox(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)

	# Cột trái: giới thiệu nhóm + bộ lọc + danh sách
	var left := UI.vbox(10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	intro_box = UI.vbox(6)
	var intro_panel := UI.panel(UI.PCB_SOFT, UI.PCB.lightened(0.5), 10, 14)
	intro_panel.add_child(intro_box)
	left.add_child(intro_panel)

	var tool := UI.panel(UI.SURFACE, UI.LINE, 10, 10)
	var tv := UI.vbox(8)
	tool.add_child(tv)
	var trow := UI.hbox(8)
	var search := LineEdit.new()
	search.placeholder_text = "Tìm theo tên, thông số…"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(t): query = t; _refresh_list())
	trow.add_child(search)
	sort_btn = OptionButton.new()
	sort_btn.item_selected.connect(func(i): sort_mode = i; _refresh_list())
	trow.add_child(sort_btn)
	var cb := CheckBox.new()
	cb.text = "Chỉ hiện linh kiện tương thích"
	cb.toggled.connect(func(on): compat_only = on; _refresh_list())
	trow.add_child(cb)
	tv.add_child(trow)
	var grow := UI.hbox(8)
	groups_box = UI.flow(6)
	groups_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(groups_box)
	count_label = UI.label("", 12, UI.MUTED, false, false)
	grow.add_child(count_label)
	tv.add_child(grow)
	left.add_child(tool)

	list_box = UI.vbox(10)
	list_scroll = UI.scroll(list_box)
	left.add_child(list_scroll)

	# Cột phải: tóm tắt cấu hình
	aside_box = UI.vbox(12)
	var aside_scroll := UI.scroll(aside_box)
	aside_scroll.custom_minimum_size.x = 380
	aside_scroll.size_flags_horizontal = Control.SIZE_FILL
	body.add_child(aside_scroll)

	Game.build_changed.connect(_refresh_all)
	_set_cat("cpu")


func _set_cat(c: String) -> void:
	cat = c
	group = ""
	sort_btn.clear()
	for t in ["Giá thấp › cao", "Giá cao › thấp", PERF_LABEL[c]]:
		sort_btn.add_item(t)
	sort_btn.select(sort_mode)
	_refresh_all()
	list_scroll.scroll_vertical = 0


func _refresh_all() -> void:
	_refresh_tabs()
	_refresh_intro()
	_refresh_groups()
	_refresh_list()
	_refresh_aside()


func _refresh_tabs() -> void:
	UI.clear(tabs_box)
	var b := Game.build()
	var issues := Game.check(b)
	for c in Game.categories:
		var t := UI.pill(c.name + ("  •" if b[c.id] != null else ""), c.id == cat)
		if b[c.id] != null:
			var bad2 := issues.any(func(i): return i.lvl == "err" and i.cats.has(c.id))
			t.add_theme_color_override("font_color", (UI.BAD if bad2 else UI.OK) if c.id != cat else Color.WHITE)
			t.add_theme_color_override("font_hover_color", t.get_theme_color("font_color"))
		t.pressed.connect(_set_cat.bind(c.id))
		tabs_box.add_child(t)


func _refresh_intro() -> void:
	UI.clear(intro_box)
	var info: Dictionary = Game.category_info[cat]
	var full := ""
	for c in Game.categories:
		if c.id == cat:
			full = c.full
	intro_box.add_child(UI.eyebrow(full, UI.PCB))
	intro_box.add_child(UI.label(info.what, 14))
	var checks := UI.flow(14)
	for x in info.checks:
		checks.add_child(UI.label("• " + x, 13, UI.PCB.darkened(0.2), false, false))
	intro_box.add_child(checks)


static func group_of(c: String, p: Dictionary) -> String:
	match c:
		"cpu": return p.name.split(" ")[0]
		"mobo": return p.socket
		"ram": return p.type
		"gpu": return "iGPU" if p.id == "none" else p.name.split(" ")[0]
		"storage": return {"hdd": "HDD", "sata": "SSD SATA", "nvme": "NVMe"}[p.kind]
		"cooler": return "Tản khí" if p.type == "air" else "Tản nước AIO"
		"psu": return "SFX" if p.get("form", "ATX") == "SFX" else "ATX"
		"case": return "Vừa main ATX" if p.forms.has("ATX") else ("mATX trở xuống" if p.forms.has("mATX") else "Chỉ Mini-ITX")
	return ""


static func perf_of(c: String, p: Dictionary) -> float:
	match c:
		"cpu": return p.gaming * 1.5 + p.multi
		"mobo": return p.vrm + p.m2 * 20
		"ram": return p.size * 100 + p.speed / 100.0
		"gpu": return p.score
		"storage": return p.read
		"cooler": return p.cap
		"psu": return p.watt
		"case": return p.gpuMax + (100 if p.airflow == "high" else 0)
	return 0


func _refresh_groups() -> void:
	UI.clear(groups_box)
	var seen: Array = []
	for p in Game.parts[cat]:
		var g := group_of(cat, p)
		if not seen.has(g):
			seen.append(g)
	var all := UI.pill("Tất cả", group == "", UI.PCB)
	all.pressed.connect(func(): group = ""; _refresh_groups(); _refresh_list())
	groups_box.add_child(all)
	for g in seen:
		var bt := UI.pill(g, group == g, UI.PCB)
		bt.pressed.connect(func(): group = g; _refresh_groups(); _refresh_list())
		groups_box.add_child(bt)


func _filtered() -> Array:
	var q := query.strip_edges().to_lower()
	var out: Array = []
	for p in Game.parts[cat]:
		if group != "" and group_of(cat, p) != group:
			continue
		if q != "" and not (p.name + " " + " ".join(specs(cat, p))).to_lower().contains(q):
			continue
		if compat_only and _errors_if(p).size() > 0:
			continue
		out.append(p)
	match sort_mode:
		0: out.sort_custom(func(a, c): return a.price < c.price)
		1: out.sort_custom(func(a, c): return a.price > c.price)
		2: out.sort_custom(func(a, c): return perf_of(cat, a) > perf_of(cat, c))
	return out


func _errors_if(p: Dictionary) -> Array:
	var sel := Game.selected.duplicate()
	sel[cat] = p.id
	return Game.check(Game.build(sel)).filter(func(i): return i.lvl == "err" and i.cats.has(cat))


func _refresh_list() -> void:
	UI.clear(list_box)
	var items := _filtered()
	count_label.text = "%d/%d linh kiện" % [items.size(), Game.parts[cat].size()]
	if items.is_empty():
		list_box.add_child(UI.label("Không có linh kiện nào khớp bộ lọc.", 15, UI.MUTED))
	for p in items:
		list_box.add_child(_card(p))


static func specs(c: String, p: Dictionary) -> Array:
	var s: Array = []
	match c:
		"cpu": s = [p.socket, p.cores, p.clock, "Có iGPU" if p.ig > 0 else "Không iGPU", "Tỏa ~%dW" % p.heat, " / ".join(p.mem)]
		"mobo": s = [p.socket, "Chipset " + p.chipset, "Mini-ITX" if p.form == "ITX" else p.form, p.mem, "%d khe RAM" % p.slots, "%d khe M.2" % p.m2, "WiFi" if p.wifi else "", "Ép xung CPU" if p.oc else ""]
		"ram": s = [p.type, "%dGB" % p.size, "%d thanh" % p.sticks, "%d MT/s" % p.speed, p.cl]
		"gpu": s = ["Dùng nhân đồ họa của CPU"] if p.id == "none" else ["%dGB VRAM" % p.vram, "~%dW" % p.tdp, "Dài %dmm" % p.len, "Đầu 12V-2x6" if p.hpwr else ("%d× 8-pin" % p.pin8 if p.pin8 > 0 else "Không cần dây nguồn phụ")]
		"storage": s = [{"hdd": "HDD SATA", "sata": "SSD SATA", "nvme": "NVMe M.2"}[p.kind], Game.cap_size(p.size), "Đọc ~%d MB/s" % p.read]
		"cooler": s = ["Tản khí" if p.type == "air" else "Tản nước AIO", "Tản ~%dW" % p.cap, ("Cao %dmm" % p.height) if p.type == "air" else ("Radiator %dmm" % p.rad)]
		"psu": s = ["%dW" % p.watt, "Chuẩn SFX" if p.get("form", "ATX") == "SFX" else "Chuẩn ATX", p.eff, "Tier " + p.tier, "ATX 3.1 · 12V-2x6" if p.atx3 else "", "Full modular" if p.modular else "Dây liền", "%d× PCIe 8-pin" % p.pin8]
		"case": s = [" / ".join(p.forms), "VGA ≤ %dmm" % p.gpuMax, "Tản ≤ %dmm" % p.coolerMax, ("Radiator ≤ %dmm" % p.radMax) if p.radMax > 0 else "Không lắp AIO", "Chỉ nguồn SFX" if p.get("psu", "") == "SFX" else "", {"low": "Gió kém", "mid": "Gió vừa", "high": "Gió tốt"}[p.airflow], "%d quạt kèm" % p.fans]
	return s.filter(func(x): return x != "")


func _card(p: Dictionary) -> Control:
	var sel: bool = Game.selected.get(cat) == p.id
	var card := PanelContainer.new()
	var st := UI.box(UI.SURFACE, UI.ACCENT if sel else UI.LINE, 10, 16, 12, 2 if sel else 1)
	card.add_theme_stylebox_override("panel", st)
	var v := UI.vbox(6)
	card.add_child(v)
	var head := UI.hbox()
	var title_l := UI.label(p.name, 16, UI.INK, true)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
	head.add_child(UI.label(Game.money(int(p.price)), 16, UI.INK, true, false))
	v.add_child(head)
	var chips := UI.flow(5)
	for x in specs(cat, p):
		chips.add_child(UI.chip(x))
	v.add_child(chips)
	var pc := UI.hbox(16)
	var pros := UI.vbox(2)
	pros.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for x in p.pros:
		pros.add_child(UI.label("+ " + x, 13, UI.OK))
	var cons := UI.vbox(2)
	cons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for x in p.cons:
		cons.add_child(UI.label("– " + x, 13, UI.BAD))
	pc.add_child(pros)
	pc.add_child(cons)
	v.add_child(pc)
	var foot := UI.hbox(10)
	var bars := _bars(p)
	if bars:
		foot.add_child(bars)
	foot.add_child(UI.spacer())
	if not Game.hard_mode:
		for e in _errors_if(p):
			var badge := UI.chip("x " + e.msg, UI.BAD_SOFT, UI.BAD)
			badge.tooltip_text = e.why
			foot.add_child(badge)
	var btn := UI.button("Bỏ chọn" if sel else "Chọn", not sel, true)
	btn.pressed.connect(func(): Game.select_part(cat, p.id))
	foot.add_child(btn)
	v.add_child(foot)
	return card


func _bars(p: Dictionary) -> Control:
	var h := UI.hbox(12)
	var add := func(l: String, val: float) -> void:
		var row := UI.hbox(6)
		row.add_child(UI.label(l, 12, UI.MUTED, false, false))
		var mt := UI.meter(val, UI.PCB, 80, 6)
		mt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mt)
		h.add_child(row)
	match cat:
		"cpu":
			add.call("Game", p.gaming / 100.0)
			add.call("Đa nhân", p.multi / 100.0)
		"gpu":
			if p.id != "none":
				add.call("Hiệu năng", p.score / 140.0)
		"storage": add.call("Tốc độ", p.read / 14000.0)
		"cooler": add.call("Sức tản", p.cap / 340.0)
		_: return null
	return h


func _refresh_aside() -> void:
	UI.clear(aside_box)
	var b := Game.build()
	var issues := Game.check(b)
	var t := Game.total(b)
	var m: Dictionary = Game.mission

	var sp := UI.panel()
	var sv := UI.vbox(4)
	sp.add_child(sv)
	var count := 0
	for c in Game.CAT_ORDER:
		if b[c] != null:
			count += 1
	var hr := UI.hbox()
	hr.add_child(UI.heading("Cấu hình", 18))
	hr.add_child(UI.spacer())
	hr.add_child(UI.label("%d/8" % count, 14, UI.MUTED, true, false))
	sv.add_child(hr)
	for c in Game.categories:
		var row := Button.new()
		row.flat = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.clip_text = true
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var part = b[c.id]
		row.text = "%s:  %s" % [c.name, part.name if part else "Chưa chọn"]
		row.add_theme_font_size_override("font_size", 13)
		row.add_theme_color_override("font_color", UI.INK if part else UI.MUTED)
		row.pressed.connect(_set_cat.bind(c.id))
		var line := UI.hbox(6)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		line.add_child(UI.label(Game.million(part.price).replace(" triệu", "tr") if part else "", 12, UI.MUTED, false, false))
		sv.add_child(line)
	var tl := UI.hbox()
	tl.add_child(UI.label("Tổng chi phí", 14, UI.MUTED))
	tl.add_child(UI.spacer())
	tl.add_child(UI.label(Game.money(t), 15, UI.INK, true, false))
	sv.add_child(tl)
	if m.budget != null:
		var over: bool = t > m.budget
		sv.add_child(UI.meter(t / m.budget, UI.BAD if over else (UI.WARN if t > m.budget * 0.92 else UI.PCB)))
		sv.add_child(UI.label(("Vượt ngân sách " + Game.million(t - m.budget)) if over else ("Còn lại %s / %s" % [Game.million(m.budget - t), Game.million(m.budget)]), 12, UI.BAD if over else UI.MUTED))
	if b.cpu or b.gpu:
		var watts := Game.power_load(b)
		var pl := UI.hbox()
		pl.add_child(UI.label("Điện năng ước tính", 14, UI.MUTED))
		pl.add_child(UI.spacer())
		pl.add_child(UI.label("%dW" % watts + (" / %dW" % b.psu.real if b.psu else ""), 14, UI.INK, true, false))
		sv.add_child(pl)
		if b.psu:
			sv.add_child(UI.meter(watts / b.psu.real, UI.BAD if watts > b.psu.real else (UI.WARN if watts > b.psu.real * 0.8 else UI.PCB)))
		else:
			sv.add_child(UI.label("Gợi ý nguồn ≥ %dW" % (ceili(watts * 1.3 / 50.0) * 50), 12, UI.MUTED))
	aside_box.add_child(sp)

	var ip := UI.panel()
	var iv := UI.vbox(6)
	ip.add_child(iv)
	iv.add_child(UI.heading("Kiểm tra tương thích", 18))
	if issues.is_empty():
		iv.add_child(UI.label("Chưa phát hiện vấn đề nào." if count > 0 else "Chọn linh kiện để bắt đầu kiểm tra.", 13, UI.OK if count > 0 else UI.MUTED))
	for lvl in ["err", "warn", "info"]:
		for i in issues:
			if i.lvl == lvl:
				var prefix: String = {"err": "Lỗi: ", "warn": "Cảnh báo: ", "info": ""}[lvl]
				iv.add_child(UI.issue_box(lvl, prefix + i.msg, i.why))
	aside_box.add_child(ip)

	var gp := UI.panel()
	var gv := UI.vbox(10)
	gp.add_child(gv)
	var hard := CheckBox.new()
	hard.text = "Chế độ thử thách: ẩn nhãn lỗi trên thẻ (+5 điểm)"
	hard.button_pressed = Game.hard_mode
	hard.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hard.toggled.connect(func(on): Game.hard_mode = on; Game.save_progress(); _refresh_list())
	gv.add_child(hard)
	var errs := issues.filter(func(i): return i.lvl == "err").size()
	var can_go := count == 8 and errs == 0
	var go := UI.button("Bắt đầu lắp ráp  ›", true)
	go.disabled = not can_go
	go.pressed.connect(func(): Game.answers.clear(); Game.step_index = 0; Game.go("assembly"))
	gv.add_child(go)
	if count < 8:
		gv.add_child(UI.label("Cần chọn đủ 8 nhóm (VGA có thể chọn “Không dùng VGA rời”).", 12, UI.MUTED))
	elif errs > 0:
		gv.add_child(UI.label("Sửa hết %d lỗi tương thích để lắp ráp." % errs, 12, UI.BAD))
	aside_box.add_child(gp)
