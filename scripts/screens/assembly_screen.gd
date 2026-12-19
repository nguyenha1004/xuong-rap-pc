extends Control
## Màn hình lắp ráp: mô hình 3D bên trái, câu hỏi tình huống bên phải.
## Trả lời đúng → vùng cần lắp sáng lên → nhấp vào vùng đó để linh kiện bay vào chỗ.

var main
var b: Dictionary
var steps: Array
var orders: Dictionary = {}      # id bước -> thứ tự đáp án đã xáo
var panel_box: VBoxContainer
var hint: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	b = Game.build()
	steps = StepBuilder.build(b)
	Game.step_index = clampi(Game.step_index, 0, steps.size() - 1)
	main.world.visible = true
	var done_keys: Array = []
	for st in steps:
		if _complete(st) and st.install != "":
			done_keys.append(st.install)
	main.rig.setup(b, done_keys)
	main.rig.target_clicked.connect(_on_target_clicked)
	main.cam.panel_frac = 0.34

	var right := UI.panel(UI.SURFACE, UI.LINE, 0, 0)
	right.anchor_left = 0.66
	right.anchor_right = 1.0
	right.anchor_bottom = 1.0
	add_child(right)
	panel_box = UI.vbox(12)
	right.add_child(UI.scroll(UI.margin(panel_box, 28, 24, 28, 24)))

	hint = UI.label("Kéo chuột để xoay · Lăn chuột để phóng to", 13, UI.MUTED, false, false)
	hint.position = Vector2(24, 20)
	add_child(hint)
	_render()


func _exit_tree() -> void:
	if main and main.rig.target_clicked.is_connected(_on_target_clicked):
		main.rig.target_clicked.disconnect(_on_target_clicked)


func _state(st: Dictionary) -> Dictionary:
	if not Game.answers.has(st.id):
		Game.answers[st.id] = {"wrong": [], "done": false, "placed": false}
	return Game.answers[st.id]


func _complete(st: Dictionary) -> bool:
	var a = Game.answers.get(st.id)
	return a != null and a.done and (st.target == "" or a.placed)


func _render() -> void:
	UI.clear(panel_box)
	var st: Dictionary = steps[Game.step_index]
	var a := _state(st)
	if not orders.has(st.id):
		var o := [0, 1, 2]
		o.shuffle()
		orders[st.id] = o

	# Thanh tiến độ: mỗi ô một bước
	var prog := UI.hbox(3)
	for i in steps.size():
		var cr := ColorRect.new()
		cr.custom_minimum_size = Vector2(0, 6)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sa = Game.answers.get(steps[i].id)
		cr.color = UI.ACCENT if i == Game.step_index else (UI.SURFACE2 if not _complete(steps[i]) else (UI.WARN if not sa.wrong.is_empty() else UI.PCB))
		cr.tooltip_text = steps[i].title
		prog.add_child(cr)
	panel_box.add_child(prog)

	panel_box.add_child(UI.eyebrow("Bước %d / %d" % [Game.step_index + 1, steps.size()]))
	panel_box.add_child(UI.heading(st.title, 26))
	panel_box.add_child(UI.label(st.why, 15, UI.MUTED))
	panel_box.add_child(UI.label(st.q, 16, UI.INK, true))

	var letters := ["A", "B", "C"]
	for k in 3:
		var oi: int = orders[st.id][k]
		var opt: Dictionary = st.opts[oi]
		var wrong: bool = a.wrong.has(oi)
		var right: bool = a.done and opt.ok
		var btn := Button.new()
		btn.text = "%s.   %s" % [letters[k], opt.t]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_override("font", UI.font_regular)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bg := UI.BAD_SOFT if wrong else (UI.OK_SOFT if right else UI.SURFACE)
		var edge := UI.BAD if wrong else (UI.OK if right else UI.LINE.darkened(0.15))
		btn.add_theme_stylebox_override("normal", UI.box(bg, edge, 8, 14, 11))
		btn.add_theme_stylebox_override("hover", UI.box(UI.ACCENT_SOFT, UI.ACCENT, 8, 14, 11))
		btn.add_theme_stylebox_override("disabled", UI.box(bg, edge, 8, 14, 11))
		btn.add_theme_color_override("font_disabled_color", UI.INK)
		btn.disabled = wrong or a.done
		btn.pressed.connect(_answer.bind(oi))
		panel_box.add_child(btn)

	if not a.wrong.is_empty() and not a.done:
		panel_box.add_child(UI.issue_box("err", "Chưa đúng. Hậu quả nếu làm vậy ngoài đời:", st.opts[a.wrong[-1]].fb))

	var correct: Dictionary = st.opts.filter(func(o): return o.ok)[0]
	if a.done:
		var title := "Chính xác ngay lần đầu!" if a.wrong.is_empty() else "Đúng rồi (sau %d lần thử)." % (a.wrong.size() + 1)
		panel_box.add_child(UI.issue_box("ok", title, correct.fb))
		if st.target != "" and not a.placed:
			main.rig.show_target(st.target)
			var f: Array = main.rig.focus_for(st.target)
			main.cam.focus(f[0], f[1])
			var wait := UI.issue_box("warn", "Nhấp vào vùng phát sáng màu cam trên mô hình để lắp.", "Có thể kéo chuột để xoay mô hình nếu vùng đó bị che.")
			panel_box.add_child(wait)
			var auto := UI.button("Lắp giúp tôi", false, true)
			auto.pressed.connect(_on_target_clicked)
			panel_box.add_child(auto)
		else:
			var tip := UI.panel(UI.PCB_SOFT, UI.PCB, 8, 14)
			var tv := UI.vbox(4)
			tv.add_child(UI.eyebrow("Mẹo thực tế", UI.PCB))
			tv.add_child(UI.label(st.tip, 14))
			tip.add_child(tv)
			panel_box.add_child(tip)
	elif a.wrong.is_empty():
		var f2: Array = main.rig.focus_for(st.target)
		main.cam.focus(f2[0], f2[1])

	var nav := UI.hbox(10)
	var back := UI.button("‹ Về chọn linh kiện" if Game.step_index == 0 else "‹ Bước trước", false, true)
	back.pressed.connect(_back)
	nav.add_child(back)
	nav.add_child(UI.spacer())
	if _complete(st):
		var nxt := UI.button("Xem kết quả  ›" if Game.step_index == steps.size() - 1 else "Bước tiếp theo  ›", true)
		nxt.pressed.connect(_next)
		nav.add_child(nxt)
	panel_box.add_child(nav)


func _answer(oi: int) -> void:
	var st: Dictionary = steps[Game.step_index]
	var a := _state(st)
	if st.opts[oi].ok:
		a.done = true
		if st.target == "" and st.install != "":
			main.rig.install(st.install)
	elif not a.wrong.has(oi):
		a.wrong.append(oi)
	_render()


func _on_target_clicked() -> void:
	var st: Dictionary = steps[Game.step_index]
	var a := _state(st)
	if not a.done or a.placed:
		return
	a.placed = true
	main.rig.hide_target()
	main.rig.install(st.install)
	_render()


func _next() -> void:
	main.rig.hide_target()
	if Game.step_index < steps.size() - 1:
		Game.step_index += 1
		_render()
	else:
		Game.go("result")


func _back() -> void:
	main.rig.hide_target()
	if Game.step_index == 0:
		Game.go("picker")
	else:
		Game.step_index -= 1
		_render()
