extends Control
## Màn hình chính: mô hình 3D trưng bày bên trái, danh sách đơn hàng bên phải.

var main


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.show_showcase()
	main.cam.panel_frac = 0.55

	var right := UI.panel(UI.SURFACE, UI.LINE, 0, 0)
	right.anchor_left = 0.45
	right.anchor_right = 1.0
	right.anchor_bottom = 1.0
	add_child(right)

	var v := UI.vbox(16)
	right.add_child(UI.scroll(UI.margin(v, 36, 32, 36, 32)))

	v.add_child(UI.eyebrow("Mô phỏng build PC cho người mới"))
	v.add_child(UI.heading("Xưởng Ráp PC", 44))
	v.add_child(UI.label("Nhận đơn hàng từ khách, chọn linh kiện trong ngân sách, kiểm tra độ tương thích rồi tự tay lắp ráp trên mô hình 3D theo đúng trình tự ngoài đời. Mỗi bước sai đều có giải thích hậu quả thật.", 16, UI.MUTED))
	var row := UI.hbox(10)
	var learn := UI.button("Kiến thức phần cứng")
	learn.pressed.connect(func(): Game.go("learn"))
	row.add_child(learn)
	v.add_child(row)

	v.add_child(UI.heading("Chọn một đơn hàng", 22))
	for m in Game.missions:
		v.add_child(_card(m))
	v.add_child(UI.label("Giá và hiệu năng là ước lượng minh họa để so sánh tương đối, không phải benchmark thực tế.", 12, UI.MUTED))

	var hint := UI.label("Kéo chuột để xoay mô hình · Lăn chuột để phóng to", 13, UI.MUTED, false, false)
	hint.position = Vector2(24, 20)
	add_child(hint)


func _card(m: Dictionary) -> Control:
	var p := UI.panel()
	var v := UI.vbox(8)
	p.add_child(v)
	var top := UI.hbox()
	top.add_child(UI.label(m.client, 13, UI.MUTED))
	top.add_child(UI.spacer())
	var lvl_col: Array = {"Dễ": [UI.OK_SOFT, UI.OK], "Vừa": [UI.WARN_SOFT, UI.WARN], "Khó": [UI.BAD_SOFT, UI.BAD]}.get(m.level, [UI.SURFACE2, UI.MUTED])
	top.add_child(UI.chip(m.level.to_upper(), lvl_col[0], lvl_col[1]))
	v.add_child(top)
	v.add_child(UI.heading(m.title, 21))
	v.add_child(UI.label(m.brief, 14))
	for g in m.goal_labels:
		v.add_child(UI.label("•  " + g, 13, UI.MUTED))
	var bottom := UI.hbox()
	bottom.add_child(UI.label(("Ngân sách " + Game.million(m.budget)) if m.budget != null else "Không giới hạn ngân sách", 15, UI.INK, true))
	bottom.add_child(UI.spacer())
	var cont: bool = Game.mission.get("id", "") == m.id and not Game.selected.is_empty()
	var go := UI.button("Tiếp tục" if cont else "Nhận việc", true, true)
	go.pressed.connect(func(): Game.start_mission(m))
	bottom.add_child(go)
	v.add_child(bottom)
	return p
