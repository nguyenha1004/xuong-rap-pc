class_name UI
## Bảng màu, font và các hàm tạo giao diện dùng chung.
## Giao diện được dựng bằng code để dễ đọc và dễ sửa trong một chỗ.

const BG := Color("e8ecea")
const SURFACE := Color("f7f9f8")
const SURFACE2 := Color("dde4e0")
const INK := Color("14201b")
const MUTED := Color("52615a")
const LINE := Color("c4cec9")
const ACCENT := Color("b0521c")
const ACCENT_SOFT := Color("f4dfd1")
const PCB := Color("1c6a55")
const PCB_SOFT := Color("d2e6de")
const OK := Color("277a3c")
const OK_SOFT := Color("d8eedc")
const WARN := Color("99640a")
const WARN_SOFT := Color("f6e8c8")
const BAD := Color("b4302a")
const BAD_SOFT := Color("f6d9d6")

static var font_regular: Font = preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
static var font_bold: Font = preload("res://assets/fonts/BeVietnamPro-Bold.ttf")
static var font_display: Font = preload("res://assets/fonts/ChakraPetch-SemiBold.ttf")


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font_regular
	t.default_font_size = 16
	t.set_color("font_color", "Label", INK)
	# Nút thường
	t.set_stylebox("normal", "Button", box(SURFACE, LINE.darkened(0.15), 8, 14, 9))
	t.set_stylebox("hover", "Button", box(SURFACE, INK, 8, 14, 9))
	t.set_stylebox("pressed", "Button", box(SURFACE2, INK, 8, 14, 9))
	t.set_stylebox("disabled", "Button", box(SURFACE2, LINE, 8, 14, 9))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), ACCENT, 8, 14, 9, 2))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", INK)
	t.set_color("font_disabled_color", "Button", MUTED.lightened(0.3))
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 15)
	# Ô nhập và danh sách chọn
	t.set_stylebox("normal", "LineEdit", box(BG, LINE.darkened(0.15), 7, 10, 7))
	t.set_stylebox("focus", "LineEdit", box(BG, ACCENT, 7, 10, 7, 2))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_stylebox("normal", "OptionButton", box(BG, LINE.darkened(0.15), 7, 10, 7))
	t.set_stylebox("hover", "OptionButton", box(BG, INK, 7, 10, 7))
	t.set_color("font_color", "OptionButton", INK)
	t.set_color("font_hover_color", "OptionButton", INK)
	t.set_stylebox("panel", "PopupMenu", box(SURFACE, LINE, 6, 6, 6))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_stylebox("hover", "PopupMenu", box(ACCENT_SOFT, Color(0, 0, 0, 0), 4, 6, 4))
	t.set_color("font_color", "CheckBox", MUTED)
	t.set_color("font_hover_color", "CheckBox", INK)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", INK)
	t.set_color("font_focus_color", "CheckBox", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("bold_font", "RichTextLabel", font_bold)
	t.set_font("normal_font", "RichTextLabel", font_regular)
	t.set_stylebox("panel", "TooltipPanel", box(INK, INK, 6, 10, 8))
	t.set_color("font_color", "TooltipLabel", SURFACE)
	return t


## Hộp nền bo góc (dùng cho khung, nút, thẻ).
static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius := 10, pad_x := 16, pad_y := 14, border_w := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func panel(bg := SURFACE, border := LINE, radius := 10, pad := 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, radius, pad, pad))
	return p


static func label(text: String, size := 16, color := INK, bold := false, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold)
	if wrap:
		# Nhãn tự xuống dòng phải được giãn ngang, nếu không sẽ bị ép hẹp thành từng chữ một
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func heading(text: String, size := 26, color := INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", font_display)
	return l


static func eyebrow(text: String, color := ACCENT) -> Label:
	var l := label(text.to_upper(), 12, color, true)
	return l


static func rich(bbcode: String, size := 15) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.selection_enabled = true
	return r


static func button(text: String, primary := false, small := false) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var px := 10 if small else 16
	var py := 5 if small else 9
	if small:
		b.add_theme_font_size_override("font_size", 13)
	if primary:
		b.add_theme_stylebox_override("normal", box(ACCENT, ACCENT, 8, px, py))
		b.add_theme_stylebox_override("hover", box(ACCENT.lightened(0.1), ACCENT, 8, px, py))
		b.add_theme_stylebox_override("pressed", box(ACCENT.darkened(0.1), ACCENT, 8, px, py))
		b.add_theme_stylebox_override("disabled", box(ACCENT.lightened(0.5), ACCENT.lightened(0.5), 8, px, py))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			b.add_theme_color_override(k, Color.WHITE)
	elif small:
		b.add_theme_stylebox_override("normal", box(SURFACE, LINE.darkened(0.15), 8, px, py))
		b.add_theme_stylebox_override("hover", box(SURFACE, INK, 8, px, py))
		b.add_theme_stylebox_override("pressed", box(SURFACE2, INK, 8, px, py))
	return b


## Nút dạng viên thuốc, bật/tắt được (dùng cho tab và bộ lọc).
static func pill(text: String, active: bool, active_color := INK) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 14)
	var bg := active_color if active else SURFACE
	var fg := Color.WHITE if active else INK
	b.add_theme_stylebox_override("normal", box(bg, active_color if active else LINE, 999, 12, 6))
	b.add_theme_stylebox_override("hover", box(bg, active_color if active else INK, 999, 12, 6))
	b.add_theme_stylebox_override("pressed", box(bg, active_color, 999, 12, 6))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	return b


static func chip(text: String, bg := SURFACE2, fg := MUTED) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, Color(0, 0, 0, 0), 4, 7, 2))
	p.add_child(label(text, 12, fg, false, false))
	return p


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func flow(sep := 6) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", sep)
	f.add_theme_constant_override("v_separation", sep)
	return f


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## Thanh tiến độ mảnh (0..1).
static func meter(value: float, color := PCB, width := 0.0, height := 8) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.value = clampf(value, 0.0, 1.0)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(width, height)
	p.add_theme_stylebox_override("background", box(SURFACE2, Color(0, 0, 0, 0), 4, 0, 0))
	p.add_theme_stylebox_override("fill", box(color, Color(0, 0, 0, 0), 4, 0, 0))
	return p


## Khung báo lỗi / cảnh báo / thông tin.
static func issue_box(lvl: String, title: String, body: String) -> PanelContainer:
	var bg: Color = {"err": BAD_SOFT, "warn": WARN_SOFT, "info": SURFACE2, "ok": OK_SOFT}[lvl]
	var edge: Color = {"err": BAD, "warn": WARN, "info": LINE.darkened(0.2), "ok": OK}[lvl]
	var p := PanelContainer.new()
	var s := box(bg, Color(0, 0, 0, 0), 6, 12, 8)
	s.border_color = edge
	s.border_width_left = 4
	p.add_theme_stylebox_override("panel", s)
	var v := vbox(2)
	v.add_child(label(title, 14, INK, true))
	if body != "":
		v.add_child(label(body, 13, MUTED))
	p.add_child(v)
	return p


static func clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


static func scroll(content: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(content)
	return s


## Lề ngoài cho một khối nội dung.
static func margin(child: Control, l := 24, t := 20, r := 24, b := 20) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(child)
	return m
