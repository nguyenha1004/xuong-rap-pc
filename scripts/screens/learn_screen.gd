extends Control
## Thư viện kiến thức phần cứng: mục lục bên trái, bài viết bên phải.
## Nội dung lấy từ data/learn.json (định dạng BBCode của RichTextLabel).

var main
var nav_box: VBoxContainer
var article: VBoxContainer
var article_scroll: ScrollContainer


func _ready() -> void:
	main.world.visible = false
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer := UI.vbox(14)
	var m := UI.margin(outer, 28, 18, 28, 18)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)

	var top := UI.hbox(12)
	var back := UI.button("‹ Quay lại", false, true)
	back.pressed.connect(func(): Game.go("picker" if not Game.mission.is_empty() else "mission"))
	top.add_child(back)
	top.add_child(UI.heading("Kiến thức phần cứng", 24))
	outer.add_child(top)

	var body := UI.hbox(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	nav_box = UI.vbox(2)
	var ns := UI.scroll(nav_box)
	ns.custom_minimum_size.x = 260
	ns.size_flags_horizontal = Control.SIZE_FILL
	body.add_child(ns)

	var ap := UI.panel(UI.SURFACE, UI.LINE, 10, 0)
	ap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	article = UI.vbox(10)
	article_scroll = UI.scroll(UI.margin(article, 36, 28, 36, 28))
	ap.add_child(article_scroll)
	body.add_child(ap)
	_show(Game.learn_id)


func _show(id: String) -> void:
	var cur: Dictionary = Game.learn[0]
	for l in Game.learn:
		if l.id == id:
			cur = l
	Game.learn_id = cur.id
	UI.clear(nav_box)
	var grp := ""
	for l in Game.learn:
		if l.group != grp:
			grp = l.group
			var gl := UI.eyebrow(grp, UI.MUTED)
			nav_box.add_child(UI.margin(gl, 10, 12, 0, 2))
		var bt := UI.pill(l.title, l.id == cur.id, UI.INK)
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.pressed.connect(_show.bind(l.id))
		nav_box.add_child(bt)
	UI.clear(article)
	article.add_child(UI.eyebrow(cur.group))
	article.add_child(UI.heading(cur.title, 32))
	var r := UI.rich(cur.bbcode, 16)
	r.add_theme_constant_override("line_separation", 4)
	article.add_child(r)
	article_scroll.scroll_vertical = 0
