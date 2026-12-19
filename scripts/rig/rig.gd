extends Node3D
## Mô hình 3D chiếc PC, dựng hoàn toàn bằng khối hình cơ bản (hộp, trụ).
## Đơn vị: mét. Trục X: lưng case (-) sang mặt trước (+). Trục Y: lên trên.
## Trục Z: vách sau gắn mainboard (-) ra phía mặt hông mở (+), nơi camera nhìn vào.
##
## Gợi ý học: sau này có thể thay từng khối hình bằng mô hình thật (.glb) làm bằng
## Blender, chỉ cần đặt đúng vị trí trong các hàm _make_*().

signal target_clicked

const CASE_X := 0.225
const CASE_H := 0.46
const CASE_Z := 0.11
const BOARD_Z := -0.086            # mặt trước của mainboard khi đã lắp vào case

var b: Dictionary = {}
var installed: Dictionary = {}     # tên bộ phận -> true
var nodes: Dictionary = {}         # tên bộ phận -> Node3D (để hiện/ẩn)
var targets: Dictionary = {}       # tên vùng nhấp -> {node, size}
var active_target := ""
var board_group: Node3D
var fans: Array[Node3D] = []
var spin := false
var bw := 0.244
var bh := 0.305
var _t := 0.0
var _target_mat: StandardMaterial3D

var mount_xform := Transform3D(Basis(), Vector3(-0.20, 0.43, BOARD_Z))
var bench_xform := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-0.12, 0.034, 0.17))


func _process(delta: float) -> void:
	_t += delta
	if _target_mat:
		_target_mat.albedo_color.a = 0.25 + 0.2 * sin(_t * 5.0)
	if spin:
		for f in fans:
			f.rotate_object_local(Vector3.UP, delta * 18.0)


# ============================ Dựng mô hình ============================

## Dựng lại toàn bộ mô hình cho cấu hình b, với các bộ phận đã lắp sẵn.
func setup(build: Dictionary, already: Array = []) -> void:
	for c in get_children():
		c.free()
	b = build
	installed.clear()
	nodes.clear()
	targets.clear()
	fans.clear()
	active_target = ""
	spin = false
	var form: String = b.mobo.form if b.mobo else "ATX"
	bw = 0.17 if form == "ITX" else 0.244
	bh = 0.17 if form == "ITX" else (0.244 if form == "mATX" else 0.305)
	_target_mat = mat(UI.ACCENT, 0, 1, true)
	_target_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_target_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_mat.no_depth_test = true

	_make_case()
	board_group = Node3D.new()
	board_group.name = "BoardGroup"
	add_child(board_group)
	board_group.transform = bench_xform
	_make_board()
	_make_bench_box()
	_make_parts()
	for k in already:
		install(k, false)


func _make_case() -> void:
	var case_col := Color("2c3431")
	var tray := Color("3b4541")
	box(self, Vector3(CASE_X * 2, CASE_H, 0.004), Vector3(0, CASE_H / 2, -CASE_Z + 0.002), tray)          # vách sau
	box(self, Vector3(CASE_X * 2, 0.006, CASE_Z * 2), Vector3(0, 0.003, 0), case_col)                    # đáy
	box(self, Vector3(CASE_X * 2, 0.006, CASE_Z * 2), Vector3(0, CASE_H - 0.003, 0), case_col)           # nóc
	box(self, Vector3(0.006, CASE_H, CASE_Z * 2), Vector3(-CASE_X + 0.003, CASE_H / 2, 0), case_col)     # lưng
	var cs = b["case"]
	var front_col := Color("4a5550") if cs and cs.airflow == "high" else Color("26302d")
	box(self, Vector3(0.006, CASE_H, CASE_Z * 2), Vector3(CASE_X - 0.003, CASE_H / 2, 0), front_col)     # mặt trước
	# Tấm che nguồn (shroud): nắp trên đặc, mặt hông trong suốt để vẫn thấy nguồn bên trong
	box(self, Vector3(CASE_X * 2 - 0.012, 0.004, CASE_Z * 2 - 0.01), Vector3(0, 0.105, 0), case_col)
	var glass := mat(Color(0.75, 0.8, 0.78, 0.22))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(self, Vector3(CASE_X * 2 - 0.012, 0.1, 0.003), Vector3(0, 0.055, CASE_Z - 0.004), null, glass)
	# Nút nguồn trên nóc
	var btn := cyl(self, 0.009, 0.006, Vector3(0.18, CASE_H + 0.003, 0.04), Color("c9a36b"), 0.8)
	_add_target("button", btn, Vector3(0.04, 0.03, 0.04), Vector3.ZERO)
	nodes["button"] = btn
	# Quạt case: 3 quạt trước + 1 quạt sau; quạt "kèm sẵn" hiện đặc, còn lại hiện mờ
	var pre: int = int(cs.fans) if cs else 0
	# Case kèm 1 quạt: thường là quạt sau; kèm thêm thì lắp dần ở mặt trước
	var front_count := clampi(pre - 1, 0, 3)
	var idx := 0
	for y in [0.38, 0.27, 0.16]:
		_make_case_fan(Vector3(CASE_X - 0.02, y, 0.0), idx < front_count, "front")
		idx += 1
	_make_case_fan(Vector3(-CASE_X + 0.02, 0.37, -0.02), pre >= 1, "rear")
	_add_target("fans", self, Vector3(0.06, 0.36, 0.16), Vector3(CASE_X - 0.03, 0.27, 0.0))
	# Vùng lắp main trên vách sau (dùng cho bước cọc đồng và đặt main)
	_add_target("mount", self, Vector3(bw + 0.02, bh + 0.02, 0.02), mount_xform.origin + Vector3(bw / 2, -bh / 2, -0.008))


func _make_case_fan(pos: Vector3, present: bool, kind: String) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.z = PI / 2          # trục quạt nằm ngang theo X
	add_child(g)
	var frame := cyl(g, 0.058, 0.025, Vector3.ZERO, Color("1d2321"))
	var hub := cyl(g, 0.02, 0.027, Vector3.ZERO, Color("3b4541"))
	fans.append(g)
	if not present:
		var ghost := mat(Color(1, 1, 1, 0.12))
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		frame.set_meta("orig", frame.material_override)
		hub.set_meta("orig", hub.material_override)
		frame.material_override = ghost
		hub.material_override = ghost
		nodes["fan_" + kind + str(fans.size())] = g
		g.set_meta("ghost", true)


func _make_bench_box() -> void:
	# Hộp giấy đặt mainboard lên khi lắp ngoài case
	var bx := box(self, Vector3(bw + 0.06, 0.03, bh + 0.06), Vector3(-0.12 + bw / 2, 0.016, 0.17 + bh / 2), Color("b89a6a"))
	nodes["bench"] = bx


## Tọa độ trong mainboard: gốc ở góc trên-trái mặt trước, X sang phải, Y xuống là âm, Z hướng ra ngoài.
func _make_board() -> void:
	var g := board_group
	var itx := bw < 0.2
	box(g, Vector3(bw, bh, 0.004), Vector3(bw / 2, -bh / 2, -0.002), Color("1f5b4b"))
	var slot := Color("12302a")
	var sock := _socket_pos()
	box(g, Vector3(0.05, 0.05, 0.004), Vector3(sock.x, sock.y, 0.002), Color("cdbf98"), null, 0.6)
	# Tản nhiệt VRM quanh socket
	box(g, Vector3(0.07, 0.014, 0.012), Vector3(sock.x, sock.y + 0.045, 0.006), Color("59645f"), null, 0.5)
	box(g, Vector3(0.014, 0.06, 0.012), Vector3(sock.x - 0.045, sock.y, 0.006), Color("59645f"), null, 0.5)
	var slots: int = int(b.mobo.slots) if b.mobo else 4
	for i in slots:
		box(g, Vector3(0.007, 0.13 if not itx else 0.115, 0.008), Vector3(_ram_x(i), -0.085, 0.004), slot)
	box(g, Vector3(0.08, 0.022, 0.002), Vector3(_m2_pos().x, _m2_pos().y, 0.001), slot)
	box(g, Vector3(0.09, 0.008, 0.01), Vector3(0.075, _pcie_y(), 0.005), slot)
	if not itx:
		box(g, Vector3(0.09, 0.008, 0.01), Vector3(0.075, -0.215 if bh < 0.3 else -0.26, 0.005), slot)
		box(g, Vector3(0.045, 0.04, 0.01), Vector3(bw - 0.04, -bh + 0.075, 0.005), Color("59645f"), null, 0.5)
	box(g, Vector3(0.01, 0.052, 0.012), Vector3(bw - 0.008, -0.1, 0.006), Color("e6e6e0"))          # 24-pin
	box(g, Vector3(0.022, 0.009, 0.01), Vector3(0.025, -0.01, 0.005), Color("e6e6e0"))              # EPS 8-pin
	box(g, Vector3(0.028, 0.007, 0.008), Vector3(bw - 0.03, -bh + 0.009, 0.004), Color("e6e6e0"))   # F_PANEL
	box(g, Vector3(0.012, 0.075, 0.03), Vector3(0.006, -0.055, 0.015), Color("8a948f"), null, 0.6)  # cụm cổng I/O
	# Chữ in trên main (silkscreen)
	label3d(g, b.cpu.socket if b.cpu else "SOCKET", Vector3(sock.x, sock.y - 0.034, 0.002))
	label3d(g, "DIMM", Vector3(_ram_x(0) + 0.015, -0.01, 0.002))
	label3d(g, "M.2_1", Vector3(_m2_pos().x, _m2_pos().y + 0.016, 0.002))
	label3d(g, "PCIEX16_1", Vector3(0.075, _pcie_y() + 0.011, 0.002))
	label3d(g, "F_PANEL", Vector3(bw - 0.03, -bh + 0.02, 0.002))
	# Đèn báo POST
	var led := sphere(g, 0.0035, Vector3(bw - 0.025, -0.14, 0.004), Color("31413b"))
	nodes["led"] = led
	# Vùng nhấp trên main
	_add_target("socket", g, Vector3(0.07, 0.07, 0.03), Vector3(sock.x, sock.y, 0.015))
	_add_target("ram", g, Vector3(slots * 0.011 + 0.012, 0.14, 0.04), Vector3(_ram_x(0) + (slots - 1) * 0.0055, -0.085, 0.02))
	_add_target("m2", g, Vector3(0.09, 0.035, 0.02), Vector3(_m2_pos().x, _m2_pos().y, 0.01))
	_add_target("pcie", g, Vector3(0.11, 0.025, 0.04), Vector3(0.075, _pcie_y(), 0.02))
	_add_target("power", g, Vector3(0.03, 0.08, 0.04), Vector3(bw - 0.008, -0.1, 0.02))
	_add_target("front", g, Vector3(0.05, 0.025, 0.03), Vector3(bw - 0.03, -bh + 0.009, 0.015))


func _socket_pos() -> Vector2:
	return Vector2(0.06, -0.06) if bw < 0.2 else Vector2(0.095, -0.075)


func _ram_x(i: int) -> float:
	return (0.118 if bw < 0.2 else 0.158) + i * 0.011


func _m2_pos() -> Vector2:
	return Vector2(0.07, -0.122) if bw < 0.2 else Vector2(0.1, -0.148)


func _pcie_y() -> float:
	return -0.15 if bw < 0.2 else -0.18


## Tạo sẵn mọi linh kiện ở trạng thái ẩn; install() sẽ cho hiện ra.
func _make_parts() -> void:
	var g := board_group
	var sock := _socket_pos()
	# CPU
	var cpu := box(g, Vector3(0.038, 0.038, 0.003), Vector3(sock.x, sock.y, 0.0055), Color("c9a36b"), null, 0.85)
	_part("cpu", cpu)
	# RAM
	var rg := Node3D.new()
	g.add_child(rg)
	var slots: int = int(b.mobo.slots)
	var idx: Array = [0, 1, 2, 3] if b.ram.sticks == 4 else ([1, 3] if slots == 4 and b.ram.sticks == 2 else ([1 if slots == 4 else 0] if b.ram.sticks == 1 else [0, 1]))
	for i in idx:
		box(rg, Vector3(0.0065, 0.128, 0.032), Vector3(_ram_x(i), -0.085, 0.024), Color("2c3a6e"), null, 0.3)
	_part("ram", rg)
	# Ổ lưu trữ
	if b.storage.kind == "nvme":
		var ssd := box(g, Vector3(0.08, 0.022, 0.004), Vector3(_m2_pos().x, _m2_pos().y, 0.004), Color("20252a"))
		label3d(ssd, "NVMe " + Game.cap_size(b.storage.size), Vector3(0, 0, 0.0025), Color(1, 1, 1, 0.8))
		_part("storage", ssd)
	else:
		var hdd: bool = b.storage.kind == "hdd"
		var dsize := Vector3(0.147, 0.026, 0.1) if hdd else Vector3(0.1, 0.007, 0.07)
		var drive := box(self, dsize, Vector3(0.13, 0.03, 0.0), Color("7d8681") if hdd else Color("2a2f2e"), null, 0.5)
		_part("storage", drive)
	_add_target("bay", self, Vector3(0.17, 0.06, 0.12), Vector3(0.13, 0.03, 0.0))
	# Tản nhiệt
	var cg := Node3D.new()
	g.add_child(cg)
	if b.cooler.type == "air":
		var h: float = b.cooler.height / 1000.0
		if h < 0.09:
			box(cg, Vector3(0.095, 0.095, h - 0.015), Vector3(sock.x, sock.y, 0.004 + (h - 0.015) / 2), Color("9aa29e"), null, 0.7)
			var tf := cyl(cg, 0.042, 0.014, Vector3(sock.x, sock.y, h - 0.004), Color("1d2321"))
			tf.rotation.x = PI / 2
			fans.append(tf)
		else:
			var w := 0.15 if b.cooler.id == "dual" else 0.125
			box(cg, Vector3(0.055 if b.cooler.id != "dual" else 0.1, w, h - 0.01), Vector3(sock.x, sock.y, 0.004 + (h - 0.01) / 2), Color("b7bdb9"), null, 0.8)
			var f := Node3D.new()
			f.position = Vector3(sock.x + (0.06 if b.cooler.id == "dual" else 0.04), sock.y, 0.004 + h / 2)
			f.rotation.z = PI / 2
			cg.add_child(f)
			cyl(f, 0.058, 0.025, Vector3.ZERO, Color("1d2321"))
			cyl(f, 0.02, 0.027, Vector3.ZERO, Color("3b4541"))
			fans.append(f)
		_part("cooler", cg)
	else:
		var pump := cyl(cg, 0.032, 0.03, Vector3(sock.x, sock.y, 0.02), Color("1d2321"))
		pump.rotation.x = PI / 2
		cyl(pump, 0.024, 0.032, Vector3.ZERO, UI.ACCENT)
		_part("cooler", cg)
		# Radiator dưới nóc case (thuộc case, không thuộc mainboard)
		var rl: float = b.cooler.rad / 1000.0 + 0.02
		var rad := box(self, Vector3(rl, 0.027, 0.125), Vector3(0.02, CASE_H - 0.03, 0.02), Color("2a302e"))
		var rpos := rad.position
		var pump_world := mount_xform * Vector3(sock.x, sock.y, 0.035)
		tube(self, [pump_world + Vector3(0.012, 0, 0), Vector3(pump_world.x + 0.012, rpos.y - 0.02, pump_world.z + 0.02), Vector3(rpos.x + rl / 2 - 0.03, rpos.y - 0.012, rpos.z)], 0.005, Color("1b1f1e"))
		tube(self, [pump_world - Vector3(0.012, 0, 0), Vector3(pump_world.x - 0.012, rpos.y - 0.02, pump_world.z + 0.035), Vector3(rpos.x + rl / 2 - 0.05, rpos.y - 0.012, rpos.z + 0.03)], 0.005, Color("1b1f1e"))
		nodes["radiator"] = rad
		rad.visible = false
		_add_target("radiator", self, Vector3(rl + 0.02, 0.05, 0.14), rpos)
	# Nguồn
	var sfx: bool = b.psu.get("form", "ATX") == "SFX"
	var psize := Vector3(0.125, 0.063, 0.1) if sfx else Vector3(0.15, 0.086, 0.14)
	var psu := box(self, psize, Vector3(-CASE_X + 0.012 + psize.x / 2, 0.006 + psize.y / 2, -0.01), Color("232826"))
	label3d(psu, "%dW" % b.psu.watt, Vector3(0, 0.0, psize.z / 2 + 0.001), Color(1, 1, 1, 0.85), 0.0009)
	_part("psu", psu)
	_add_target("psu", self, psize + Vector3(0.02, 0.02, 0.02), psu.position)
	# Cọc đồng
	var sg := Node3D.new()
	add_child(sg)
	for p in _hole_positions():
		var st := cyl(sg, 0.003, 0.008, mount_xform * Vector3(p.x, p.y, -0.005), Color("c9a36b"), 0.9)
		st.rotation.x = PI / 2
	_part("standoff", sg)
	# Dây nguồn main: 24-pin và 8-pin CPU
	var cab := Node3D.new()
	add_child(cab)
	var top_psu := Vector3(-CASE_X + 0.09, 0.11, 0.03)
	var p24 := mount_xform * Vector3(bw - 0.008, -0.1, 0.01)
	var peps := mount_xform * Vector3(0.025, -0.01, 0.01)
	tube(cab, [top_psu, Vector3(p24.x + 0.03, 0.12, 0.03), Vector3(p24.x + 0.03, p24.y, 0.0), p24 + Vector3(0.005, 0, 0)], 0.006, UI.ACCENT)
	tube(cab, [top_psu + Vector3(-0.06, 0, -0.04), Vector3(-CASE_X + 0.02, 0.2, -0.06), Vector3(-CASE_X + 0.02, peps.y + 0.02, -0.06), peps + Vector3(0, 0.005, 0)], 0.004, UI.ACCENT)
	_part("cables", cab)
	# VGA
	if b.gpu.id != "none":
		var gl: float = b.gpu.len / 1000.0
		var gg := Node3D.new()
		g.add_child(gg)
		var gy := _pcie_y() - 0.03
		box(gg, Vector3(gl, 0.05, 0.12), Vector3(0.01 + gl / 2, gy, 0.068), Color("2a2f2e"), null, 0.4)
		box(gg, Vector3(gl * 0.9, 0.004, 0.006), Vector3(0.01 + gl / 2, gy + 0.026, 0.125), UI.ACCENT)
		var n := 3 if gl > 0.28 else 2
		for i in n:
			var fc := cyl(gg, 0.04, 0.006, Vector3(0.01 + gl / (n * 2.0) * (2 * i + 1), gy - 0.026, 0.07), Color("161a19"))
			fans.append(fc)
		label3d(gg, Game.short_name(b.gpu.name), Vector3(0.01 + gl / 2, gy, 0.1285), Color(1, 1, 1, 0.85), 0.0008)
		_part("gpu", gg)
		# Dây nguồn VGA
		var gp := Node3D.new()
		add_child(gp)
		var conn := mount_xform * Vector3(0.01 + gl - 0.05, gy + 0.026, 0.1)
		tube(gp, [Vector3(-CASE_X + 0.1, 0.11, 0.06), Vector3(conn.x - 0.02, 0.12, 0.09), Vector3(conn.x, conn.y + 0.04, conn.z), conn], 0.005, UI.ACCENT)
		_part("gpupower", gp)
		_add_target("gpupower", g, Vector3(0.06, 0.03, 0.04), Vector3(0.01 + gl - 0.05, gy + 0.026, 0.1))
	# Dây front panel
	var fp := Node3D.new()
	add_child(fp)
	var pfp := mount_xform * Vector3(bw - 0.03, -bh + 0.009, 0.01)
	tube(fp, [pfp, Vector3(pfp.x + 0.03, pfp.y - 0.01, 0.0), Vector3(CASE_X - 0.03, pfp.y - 0.02, -0.03), Vector3(CASE_X - 0.008, 0.44, -0.03)], 0.002, Color("8a948f"))
	_part("front", fp)


func _hole_positions() -> Array:
	var pts := [Vector2(0.007, -0.007), Vector2(bw - 0.007, -0.007), Vector2(0.007, -bh + 0.007), Vector2(bw - 0.007, -bh + 0.007)]
	if bw > 0.2:
		pts += [Vector2(bw / 2, -0.007), Vector2(bw / 2, -bh / 2), Vector2(0.007, -bh / 2), Vector2(bw - 0.007, -bh / 2)]
	return pts


func _part(key: String, n: Node3D) -> void:
	n.visible = false
	nodes[key] = n


# ============================ Lắp ráp ============================

func install(key: String, animate := true) -> void:
	if key == "" or installed.has(key):
		return
	installed[key] = true
	match key:
		"mobo":
			nodes["standoff"].visible = false
			if animate:
				var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
				tw.tween_property(board_group, "transform", mount_xform, 1.0)
				tw.tween_callback(func(): nodes["bench"].visible = false)
			else:
				board_group.transform = mount_xform
				nodes["bench"].visible = false
		"fans":
			for f in fans:
				if f.get_meta("ghost", false):
					for c in f.get_children():
						if c.has_meta("orig"):
							c.material_override = c.get_meta("orig")
		"post":
			var led: MeshInstance3D = nodes["led"]
			led.material_override = mat(Color("4ade80"), 0, 0.3, true)
			spin = true
		"cooler":
			_show(nodes["cooler"], animate)
			if nodes.has("radiator"):
				_show(nodes["radiator"], animate)
		_:
			if nodes.has(key):
				_show(nodes[key], animate)


func _show(n: Node3D, animate: bool) -> void:
	n.visible = true
	if not animate:
		return
	var end := n.position
	n.position = end + Vector3(0, 0, 0.12) if n.get_parent() == board_group or n.get_parent().get_parent() == board_group else end + Vector3(0, 0.12, 0)
	n.scale = Vector3.ONE * 0.85
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", end, 0.55)
	tw.tween_property(n, "scale", Vector3.ONE, 0.55)


# ============================ Vùng nhấp ============================

func _add_target(id: String, parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _target_mat
	mi.position = pos
	mi.visible = false
	parent.add_child(mi)
	targets[id] = {"node": mi, "size": size}


func show_target(id: String) -> void:
	hide_target()
	if targets.has(id):
		active_target = id
		targets[id].node.visible = true


func hide_target() -> void:
	if targets.has(active_target):
		targets[active_target].node.visible = false
	active_target = ""


## Kiểm tra tia từ camera qua vị trí chuột có trúng vùng đang sáng không.
func try_click(cam: Camera3D, screen_pos: Vector2) -> bool:
	if active_target == "":
		return false
	var t: Dictionary = targets[active_target]
	var node: Node3D = t.node
	var inv := node.global_transform.affine_inverse()
	var o := inv * cam.project_ray_origin(screen_pos)
	var d := (inv.basis * cam.project_ray_normal(screen_pos)).normalized()
	var aabb := AABB(-t.size / 2 - Vector3.ONE * 0.01, t.size + Vector3.ONE * 0.02)
	if aabb.intersects_ray(o, d) != null:
		target_clicked.emit()
		return true
	return false


## Điểm camera nên nhìn vào và khoảng cách phù hợp cho từng vùng.
func focus_for(id: String) -> Array:
	if id == "" or not targets.has(id):
		var on_bench := not installed.has("mobo")
		return [Vector3(0.0, 0.08, 0.3) if on_bench else Vector3(0, 0.24, 0), 0.75 if on_bench else 1.0]
	var p: Vector3 = targets[id].node.global_position
	var dist: float = {"mount": 0.95, "fans": 0.9, "psu": 0.75, "bay": 0.75, "radiator": 0.85, "button": 0.75}.get(id, 0.62)
	return [p, dist]


# ============================ Hàm dựng khối ============================

static func mat(c: Color, metallic := 0.0, rough := 0.6, emissive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	if emissive:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	return m


func box(parent: Node, size: Vector3, pos: Vector3, c: Variant = null, material: Material = null, metallic := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.material_override = material if material else mat(c if c != null else Color.GRAY, metallic, 0.45 if metallic > 0 else 0.7)
	parent.add_child(mi)
	return mi


func cyl(parent: Node, r: float, h: float, pos: Vector3, c: Color, metallic := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 24
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat(c, metallic)
	parent.add_child(mi)
	return mi


func sphere(parent: Node, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat(c)
	parent.add_child(mi)
	return mi


## Dây cáp: chuỗi đoạn trụ nối các điểm.
func tube(parent: Node, pts: Array, r: float, c: Color) -> void:
	var m := mat(c, 0.0, 0.8)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var e: Vector3 = pts[i + 1]
		var seg_len := a.distance_to(e)
		if seg_len < 0.0001:
			continue
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = seg_len + r
		cm.radial_segments = 8
		mi.mesh = cm
		mi.material_override = m
		parent.add_child(mi)
		var up := (e - a).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		mi.transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), (a + e) / 2)


func label3d(parent: Node, text: String, pos: Vector3, c := Color(1, 1, 1, 0.7), px := 0.0006) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font_bold
	l.font_size = 32
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)
	return l
