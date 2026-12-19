extends Control
## Màn hình kết quả: điểm, yêu cầu khách hàng, FPS ước tính, bài học rút ra.

var main


func _ready() -> void:
	main.world.visible = false
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var r := Game.score()
	var b: Dictionary = r.b
	var p: Dictionary = r.p
	var m: Dictionary = Game.mission

	var v := UI.vbox(16)
	var sc := UI.scroll(UI.margin(v, 40, 28, 40, 28))
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sc)

	# Điểm tổng
	var top := UI.panel()
	var th := UI.hbox(28)
	top.add_child(th)
	var grade := PanelContainer.new()
	var gs := UI.box(UI.SURFACE, UI.ACCENT, 70, 0, 0, 6)
	grade.add_theme_stylebox_override("panel", gs)
	grade.custom_minimum_size = Vector2(130, 130)
	var gv := UI.vbox(0)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	var gl := UI.heading(r.grade, 60, UI.ACCENT)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gl)
	var pts := UI.label("%d/100" % r.points, 14, UI.INK, true, false)
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(pts)
	grade.add_child(gv)
	th.add_child(grade)
	var info := UI.vbox(8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.eyebrow("%s · %s" % [m.client, m.title]))
	var verdict: String = {"S": "Xuất sắc! Khách hàng cực kỳ hài lòng.", "A": "Rất tốt. Máy chạy ổn, chỉ còn vài điểm có thể tối ưu.",
		"B": "Khá. Máy chạy được nhưng còn một số điểm chưa tối ưu.", "C": "Tạm được. Hãy xem lại các cảnh báo và lỗi lắp ráp bên dưới.",
		"D": "Cần làm lại. Đọc kỹ bài học rồi thử thêm lần nữa nhé."}[r.grade]
	info.add_child(UI.heading(verdict, 26))
	var sub := "Tổng chi phí %s" % Game.money(r.total)
	if m.budget != null:
		sub += " trên ngân sách " + Game.million(m.budget)
	sub += ". " + ("Bạn sai ở %d bước lắp ráp." % r.mistakes.size() if not r.mistakes.is_empty() else "Lắp ráp không sai bước nào.")
	info.add_child(UI.label(sub, 15, UI.MUTED))
	var bars := GridContainer.new()
	bars.columns = 4
	bars.add_theme_constant_override("h_separation", 16)
	for item in [["Mục tiêu khách hàng", r.goal_pts, 35], ["Lắp ráp đúng", r.asm_pts, 30], ["Tương thích & an toàn", r.compat, 25], ["Ngân sách", r.budget_pts, 10]]:
		var bv := UI.vbox(3)
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bl := UI.hbox()
		bl.add_child(UI.label(item[0], 12, UI.MUTED, false, false))
		bl.add_child(UI.spacer())
		bl.add_child(UI.label("%d/%d" % [item[1], item[2]], 12, UI.INK, true, false))
		bv.add_child(bl)
		bv.add_child(UI.meter(float(item[1]) / item[2]))
		bars.add_child(bv)
	info.add_child(bars)
	th.add_child(info)
	v.add_child(top)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)

	var goals := _section("Yêu cầu của khách")
	for g in r.goals:
		var row := UI.hbox(10)
		row.add_child(UI.label("+" if g.ok else "x", 16, UI.OK if g.ok else UI.BAD, true, false))
		var gl2 := UI.label(g.label, 15)
		gl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gl2)
		row.add_child(UI.label(g.val, 13, UI.MUTED, false, false))
		goals.add_child(row)
	grid.add_child(goals.get_parent())

	var perf := _section("Hiệu năng ước tính")
	for item in [["Game AAA · 1080p High", p.aaa1080], ["Game AAA · 1440p High", p.aaa1440], ["Game AAA · 4K High", p.aaa4k], ["Game eSports · 1080p", p.es]]:
		var row := UI.hbox(10)
		var l := UI.label(item[0], 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.label("%d FPS" % item[1], 14, UI.INK, true, false))
		var col := UI.OK if item[1] >= 90 else (UI.PCB if item[1] >= 55 else (UI.WARN if item[1] >= 30 else UI.BAD))
		var mt := UI.meter(item[1] / 270.0, col, 90, 6)
		mt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mt)
		perf.add_child(row)
	var lim := "CPU" if p.cpu_cap < p.gpu1440 else "VGA"
	perf.add_child(UI.label("Ở 1440p, giới hạn FPS nằm ở %s. %s" % [lim, "VGA còn dư sức, CPU đang là nút thắt." if lim == "CPU" else "Đây là điều bình thường: ở độ phân giải cao VGA nên là phần làm việc nặng nhất."], 13, UI.MUTED))
	grid.add_child(perf.get_parent())

	var stats := _section("Thông số vận hành")
	for item in [["Điểm đa nhân", "%d/100" % p.multi], ["Nhiệt CPU khi tải nặng", "%d°C%s" % [p.temp, " · giảm xung" if p.thr < 1 else ""]],
			["Điện năng tối đa", "%dW" % p.load], ["Tải nguồn", "%d%% của %dW" % [roundi(p.load * 100.0 / b.psu.real), b.psu.watt]]]:
		var row := UI.hbox()
		row.add_child(UI.label(item[0], 15, UI.MUTED))
		row.add_child(UI.spacer())
		row.add_child(UI.label(item[1], 15, UI.INK, true, false))
		stats.add_child(row)
	grid.add_child(stats.get_parent())

	var cfg := _section("Cấu hình đã ráp")
	for c in Game.categories:
		var row := UI.hbox(10)
		var cn := UI.label(c.name, 13, UI.MUTED, false, false)
		cn.custom_minimum_size.x = 80
		row.add_child(cn)
		var pn := UI.label(b[c.id].name, 14)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pn)
		row.add_child(UI.label(Game.million(b[c.id].price).replace(" triệu", "tr"), 13, UI.INK, false, false))
		cfg.add_child(row)
	grid.add_child(cfg.get_parent())
	for child in grid.get_children():
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var lessons := _section("Bài học rút ra")
	for x in r.mistakes:
		lessons.add_child(UI.issue_box("err", "Lắp ráp · " + x.title, x.fb))
	for i in r.issues:
		if i.lvl != "err":
			lessons.add_child(UI.issue_box(i.lvl, i.msg, i.why))
	if r.mistakes.is_empty() and r.issues.is_empty():
		lessons.add_child(UI.label("Không có lỗi hay cảnh báo nào. Bạn đã sẵn sàng build máy thật!", 15, UI.OK, true))
	v.add_child(lessons.get_parent())

	var nav := UI.hbox(10)
	var edit := UI.button("‹ Chỉnh lại cấu hình")
	edit.pressed.connect(func(): Game.go("picker"))
	nav.add_child(edit)
	nav.add_child(UI.spacer())
	var again := UI.button("Lắp ráp lại")
	again.pressed.connect(func(): Game.answers.clear(); Game.step_index = 0; Game.go("assembly"))
	nav.add_child(again)
	var other := UI.button("Nhận đơn hàng khác", true)
	other.pressed.connect(func(): Game.go("mission"))
	nav.add_child(other)
	v.add_child(nav)


## Tạo một khung có tiêu đề; trả về hộp chứa nội dung (cha của nó là khung).
func _section(title: String) -> VBoxContainer:
	var p := UI.panel()
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.heading(title, 19))
	return v
