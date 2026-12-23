extends Node3D
## Mô hình 3D chiếc PC, dựng hoàn toàn bằng code từ các khối hình cơ bản
## (hộp, trụ, vòng xuyến) và vài ảnh vân bề mặt tạo bằng thuật toán.
## Đơn vị: mét. Trục X: lưng case (-) sang mặt trước (+). Trục Y: lên trên.
## Trục Z: vách sau gắn mainboard (-) ra phía mặt hông mở (+), nơi camera nhìn vào.
##
## Gợi ý học: sau này có thể thay từng khối bằng mô hình thật (.glb) làm bằng
## Blender, chỉ cần đặt đúng vị trí trong các hàm _make_*().

signal target_clicked

const CASE_X := 0.225
const CASE_H := 0.46
const CASE_Z := 0.11
const BOARD_Z := -0.086            # mặt trước của mainboard khi đã lắp vào case

# Bảng màu vật liệu
const C_CASE := Color("1f2523")
const C_TRAY := Color("2b3230")
const C_PCB := Color("173f35")
const C_PCB_DARK := Color("0f2a24")
const C_SLOT := Color("1a1d1c")
const C_METAL := Color("aeb4b1")
const C_HEATSINK := Color("4b5350")
const C_COPPER := Color("c27a48")
const C_FAN := Color("1b201f")
const C_BLADE := Color("2c3331")
const C_SLEEVE := Color("e6e9e6")
const C_SHROUD := Color("23272a")

var b: Dictionary = {}
var installed: Dictionary = {}     # tên bộ phận -> true
var nodes: Dictionary = {}         # tên bộ phận -> Node3D (để hiện/ẩn)
var targets: Dictionary = {}       # tên vùng nhấp -> {node, size}
var active_target := ""
var board_group: Node3D
var fans: Array[Node3D] = []       # rôto quạt, quay sau khi khởi động
var extra_fans: Array[Node3D] = [] # quạt case người chơi lắp thêm
var fan_ghosts: Array[Node3D] = []
var spin := false
var bw := 0.244
var bh := 0.305
var _t := 0.0
var _target_mat: StandardMaterial3D
var _rgb: StandardMaterial3D       # vật liệu đèn RGB dùng chung
var _mats := {}
static var _tex := {}

var mount_xform := Transform3D(Basis(), Vector3(-0.20, 0.43, BOARD_Z))
var bench_xform := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-0.12, 0.034, 0.17))


func _process(delta: float) -> void:
	_t += delta
	if _target_mat:
		_target_mat.albedo_color.a = 0.25 + 0.2 * sin(_t * 5.0)
	if spin:
		for f in fans:
			f.rotate_object_local(Vector3.UP, delta * 18.0)
		var c := Color.from_hsv(fmod(_t * 0.08, 1.0), 0.7, 1.0)
		_rgb.albedo_color = c
		_rgb.emission = c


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
	extra_fans.clear()
	fan_ghosts.clear()
	active_target = ""
	spin = false
	var form: String = b.mobo.form if b.mobo else "ATX"
	bw = 0.17 if form == "ITX" else 0.244
	bh = 0.17 if form == "ITX" else (0.244 if form == "mATX" else 0.305)
	_target_mat = mat(UI.ACCENT, 0, 1, true)
	_target_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_target_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_mat.no_depth_test = true
	_rgb = mat(Color("5a605e"), 0.0, 0.4)
	_rgb.emission_enabled = true
	_rgb.emission = Color.BLACK
	_rgb.emission_energy_multiplier = 1.6

	_make_desk()
	_make_case()
	board_group = Node3D.new()
	board_group.name = "BoardGroup"
	add_child(board_group)
	board_group.transform = bench_xform
	_make_board()
	_make_parts()
	for k in already:
		install(k, false)


func _make_desk() -> void:
	# Mặt bàn sáng màu và tấm thảm chống tĩnh điện bên dưới chỗ đặt mainboard
	box(self, Vector3(1.8, 0.03, 1.1), Vector3(0.05, -0.027, 0.2), Color("b8b2a8"))
	box(self, Vector3(0.62, 0.003, 0.5), Vector3(0.05, -0.0105, 0.26), Color("3b4a47"))
	# Hộp giấy đặt mainboard lên khi lắp ngoài case
	var bx := box(self, Vector3(bw + 0.06, 0.042, bh + 0.06), Vector3(-0.12 + bw / 2, 0.012, 0.17 + bh / 2), Color("8f6e45"))
	box(bx, Vector3(bw + 0.062, 0.003, 0.03), Vector3(0, 0.015, (bh + 0.06) / 2 - 0.02), Color("1c1f1e"))
	nodes["bench"] = bx


func _make_case() -> void:
	# Chân đế
	for x in [-CASE_X + 0.03, CASE_X - 0.03]:
		for z in [-CASE_Z + 0.02, CASE_Z - 0.02]:
			cyl(self, 0.012, 0.012, Vector3(x, -0.006, z), Color("111413"))
	# Vách sau (tray) với lỗ đi dây bọc cao su
	box(self, Vector3(CASE_X * 2, CASE_H, 0.004), Vector3(0, CASE_H / 2, -CASE_Z + 0.002), C_TRAY)
	for y in [0.37, 0.27, 0.17]:
		box(self, Vector3(0.014, 0.06, 0.003), Vector3(mount_xform.origin.x + bw + 0.022, y, -CASE_Z + 0.005), Color("0c0f0e"))
	box(self, Vector3(CASE_X * 2, 0.006, CASE_Z * 2), Vector3(0, 0.003, 0), C_CASE)                     # đáy
	box(self, Vector3(CASE_X * 2, 0.006, CASE_Z * 2), Vector3(0, CASE_H - 0.003, 0), C_CASE)            # nóc
	box(self, Vector3(0.006, CASE_H, CASE_Z * 2), Vector3(-CASE_X + 0.003, CASE_H / 2, 0), C_CASE)      # lưng
	# Nắp chắn khe PCI ở lưng case
	for i in 4:
		box(self, Vector3(0.004, 0.012, 0.09), Vector3(-CASE_X + 0.008, 0.24 - i * 0.02, -0.02), Color("3a413e"), null, 0.6)
	var cs = b["case"]
	var airy: bool = cs != null and cs.airflow == "high"
	box(self, Vector3(0.006, CASE_H, CASE_Z * 2), Vector3(CASE_X - 0.003, CASE_H / 2, 0), C_CASE)       # mặt trước
	# Mặt trước dạng lưới đục lỗ (case thoáng) hoặc tấm kính tối (case bí)
	var front := StandardMaterial3D.new()
	if airy:
		front.albedo_texture = _perf_texture()
		front.uv1_scale = Vector3(CASE_Z * 2 / 0.02, CASE_H / 0.02, 1)
		front.roughness = 0.7
	else:
		front.albedo_color = Color("101615")
		front.roughness = 0.1
		front.metallic = 0.3
	quad(self, Vector2(CASE_Z * 2 - 0.01, CASE_H - 0.02), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(CASE_X + 0.0005, CASE_H / 2, 0)), front)
	quad(self, Vector2(CASE_Z * 2 - 0.01, CASE_H - 0.02), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(CASE_X - 0.0065, CASE_H / 2, 0)), front)
	# Tấm che nguồn (shroud): nắp đục lỗ thông gió, mặt hông trong suốt để vẫn thấy nguồn
	box(self, Vector3(CASE_X * 2 - 0.012, 0.004, CASE_Z * 2 - 0.01), Vector3(0, 0.105, 0), C_CASE)
	var vent := StandardMaterial3D.new()
	vent.albedo_texture = _perf_texture()
	vent.uv1_scale = Vector3(6, 4, 1)
	quad(self, Vector2(0.12, 0.08), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.05, 0.1072, 0.02)), vent)
	var glass := mat(Color(0.75, 0.8, 0.78, 0.18))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(self, Vector3(CASE_X * 2 - 0.012, 0.1, 0.003), Vector3(0, 0.055, CASE_Z - 0.004), null, glass)
	# Nút nguồn và cổng USB trên nóc
	var btn := cyl(self, 0.009, 0.006, Vector3(0.18, CASE_H + 0.003, 0.04), Color("c9ccca"), 0.8)
	var ring := torus(btn, 0.009, 0.0105, Vector3(0, 0.002, 0), null, _rgb)
	ring.scale = Vector3(1, 0.5, 1)
	_add_target("button", btn, Vector3(0.04, 0.03, 0.04), Vector3.ZERO)
	nodes["button"] = btn
	for z in [-0.01, -0.03]:
		box(self, Vector3(0.006, 0.002, 0.014), Vector3(0.18, CASE_H + 0.001, z), Color("0d1110"))
	# Quạt case: 3 quạt trước + 1 quạt sau; quạt đi kèm hiện sẵn, quạt còn thiếu hiện mờ
	var pre: int = int(cs.fans) if cs else 0
	var front_count := clampi(pre - 1, 0, 3)
	var idx := 0
	for y in [0.38, 0.265, 0.15]:
		_make_case_fan(Vector3(CASE_X - 0.02, y, 0.0), idx < front_count)
		idx += 1
	_make_case_fan(Vector3(-CASE_X + 0.02, 0.37, -0.02), pre >= 1)
	_add_target("fans", self, Vector3(0.06, 0.36, 0.16), Vector3(CASE_X - 0.03, 0.265, 0.0))
	# Vùng lắp main trên vách sau (dùng cho bước cọc đồng và đặt main)
	_add_target("mount", self, Vector3(bw + 0.02, bh + 0.02, 0.02), mount_xform.origin + Vector3(bw / 2, -bh / 2, -0.008))


func _make_case_fan(pos: Vector3, present: bool) -> void:
	var g := fan(self, 0.12, 0.025, true)
	g.position = pos
	g.rotation.z = PI / 2          # trục quạt nằm ngang theo X
	if not present:
		g.visible = false
		extra_fans.append(g)
		var ghost_mat := mat(Color(1, 1, 1, 0.18))
		ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var gh := Node3D.new()
		gh.position = pos
		gh.rotation.z = PI / 2
		add_child(gh)
		box(gh, Vector3(0.12, 0.024, 0.12), Vector3.ZERO, null, ghost_mat)
		fan_ghosts.append(gh)


## Tọa độ trong mainboard: gốc ở góc trên-trái mặt trước, X sang phải, Y xuống là âm, Z hướng ra ngoài.
func _make_board() -> void:
	var g := board_group
	var itx := bw < 0.2
	box(g, Vector3(bw, bh, 0.004), Vector3(bw / 2, -bh / 2, -0.002), C_PCB_DARK)
	var pcb := StandardMaterial3D.new()
	pcb.albedo_texture = _pcb_texture()
	pcb.uv1_scale = Vector3(bw / 0.244, bh / 0.305, 1)
	pcb.roughness = 0.45
	quad(g, Vector2(bw, bh), Transform3D(Basis(), Vector3(bw / 2, -bh / 2, 0.0002)), pcb)
	for p in _hole_positions():
		_rx(cyl(g, 0.0035, 0.0006, Vector3(p.x, p.y, 0.0004), Color("c9b37e"), 0.8))

	var sock := _socket_pos()
	# Socket: khung kim loại, vùng chân tiếp xúc, cần khóa
	box(g, Vector3(0.054, 0.054, 0.004), Vector3(sock.x, sock.y, 0.002), C_METAL, null, 0.85)
	box(g, Vector3(0.04, 0.04, 0.0042), Vector3(sock.x, sock.y, 0.0022), Color("6e5a35"), null, 0.6)
	var lever := cyl(g, 0.0013, 0.056, Vector3(sock.x + 0.031, sock.y, 0.004), C_METAL, 0.9)
	lever.rotation = Vector3.ZERO
	# Tản VRM có rãnh quanh socket
	var vrm_top := box(g, Vector3(0.076, 0.016, 0.015), Vector3(sock.x, sock.y + 0.048, 0.0075), C_HEATSINK, null, 0.6)
	var vrm_left := box(g, Vector3(0.016, 0.066, 0.015), Vector3(sock.x - 0.048, sock.y, 0.0075), C_HEATSINK, null, 0.6)
	for i in 6:
		box(vrm_top, Vector3(0.0015, 0.0165, 0.004), Vector3(-0.03 + i * 0.012, 0, 0.0065), Color("2d3331"))
		box(vrm_left, Vector3(0.0165, 0.0015, 0.004), Vector3(0, -0.026 + i * 0.0105, 0.0065), Color("2d3331"))
	# Tụ điện cạnh socket
	for i in 4:
		_rx(cyl(g, 0.0032, 0.008, Vector3(sock.x + 0.04, sock.y - 0.018 + i * 0.012, 0.004), Color("1c1f1e"), 0.3))
	# Khe RAM với lẫy khóa hai đầu
	var slots: int = int(b.mobo.slots) if b.mobo else 4
	var slot_len := 0.115 if itx else 0.13
	for i in slots:
		var sx := _ram_x(i)
		box(g, Vector3(0.0068, slot_len, 0.008), Vector3(sx, -0.085, 0.004), C_SLOT)
		for e in [-1, 1]:
			box(g, Vector3(0.0072, 0.006, 0.01), Vector3(sx, -0.085 + e * (slot_len / 2 + 0.002), 0.005), Color("8b918e"))
	# Khe M.2: đầu cắm và ốc giữ
	var m2 := _m2_pos()
	box(g, Vector3(0.006, 0.022, 0.004), Vector3(m2.x - 0.042, m2.y, 0.002), C_SLOT)
	_rx(cyl(g, 0.002, 0.004, Vector3(m2.x + 0.04, m2.y, 0.002), Color("c9b37e"), 0.8))
	label3d(g, "M.2_1", Vector3(m2.x, m2.y + 0.016, 0.0005))
	# Khe PCIe: khe đầu có viền kim loại gia cố
	box(g, Vector3(0.092, 0.0085, 0.011), Vector3(0.075, _pcie_y(), 0.0055), C_METAL, null, 0.85)
	box(g, Vector3(0.089, 0.006, 0.0115), Vector3(0.075, _pcie_y(), 0.0057), C_SLOT)
	label3d(g, "PCIEX16_1", Vector3(0.075, _pcie_y() + 0.011, 0.0005))
	if not itx:
		var p2 := -0.215 if bh < 0.3 else -0.26
		box(g, Vector3(0.089, 0.0065, 0.01), Vector3(0.075, p2, 0.005), C_SLOT)
		label3d(g, "PCIEX16_2 (x4)", Vector3(0.075, p2 + 0.01, 0.0005))
		# Tản chipset và pin CMOS
		var chip := box(g, Vector3(0.046, 0.042, 0.009), Vector3(bw - 0.04, -bh + 0.075, 0.0045), C_HEATSINK, null, 0.7)
		box(chip, Vector3(0.03, 0.003, 0.0006), Vector3(0, 0, 0.0048), UI.ACCENT)
		_rx(cyl(g, 0.01, 0.003, Vector3(0.155, -0.205 if bh > 0.3 else -0.19, 0.0015), C_METAL, 0.9))
		# Cổng SATA
		for i in 4:
			box(g, Vector3(0.008, 0.006, 0.01), Vector3(bw - 0.008, -bh + 0.12 + i * 0.009, 0.005), Color("2a2f2d"))
	# Đầu cắm nguồn và chân header
	box(g, Vector3(0.01, 0.052, 0.012), Vector3(bw - 0.008, -0.1, 0.006), Color("eceee9"))
	box(g, Vector3(0.004, 0.048, 0.0005), Vector3(bw - 0.008, -0.1, 0.0123), Color("2c302e"))
	box(g, Vector3(0.022, 0.009, 0.01), Vector3(0.025, -0.01, 0.005), Color("eceee9"))
	box(g, Vector3(0.028, 0.007, 0.008), Vector3(bw - 0.03, -bh + 0.009, 0.004), Color("1c1f1e"))
	# Cụm cổng I/O có ốp che
	var io := box(g, Vector3(0.024, 0.085, 0.032), Vector3(0.012, -0.055, 0.016), Color("2a2f2d"), null, 0.4)
	box(io, Vector3(0.0006, 0.07, 0.003), Vector3(0.0122, 0, 0.012), UI.ACCENT)
	# Chip âm thanh
	box(g, Vector3(0.008, 0.008, 0.0015), Vector3(0.03, -bh + 0.03, 0.0008), Color("111312"))
	# Chữ in trên main
	label3d(g, b.cpu.socket if b.cpu else "SOCKET", Vector3(sock.x, sock.y - 0.036, 0.0005))
	label3d(g, "DIMM", Vector3(_ram_x(0) + 0.015, -0.012, 0.0005))
	label3d(g, "F_PANEL", Vector3(bw - 0.03, -bh + 0.02, 0.0005))
	# Đèn báo POST
	var led := sphere(g, 0.0032, Vector3(bw - 0.025, -0.14, 0.003), Color("31413b"))
	nodes["led"] = led
	# Vùng nhấp trên main
	_add_target("socket", g, Vector3(0.07, 0.07, 0.03), Vector3(sock.x, sock.y, 0.015))
	_add_target("ram", g, Vector3(slots * 0.011 + 0.012, 0.14, 0.04), Vector3(_ram_x(0) + (slots - 1) * 0.0055, -0.085, 0.02))
	_add_target("m2", g, Vector3(0.09, 0.035, 0.02), Vector3(m2.x, m2.y, 0.01))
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
	_make_cpu(g, sock)
	_make_ram(g)
	_make_storage(g)
	_make_cooler(g, sock)
	_make_psu()
	# Cọc đồng lục giác
	var sg := Node3D.new()
	add_child(sg)
	for p in _hole_positions():
		var st := cyl(sg, 0.0032, 0.008, mount_xform * Vector3(p.x, p.y, -0.005), Color("c9a36b"), 0.9, 6)
		st.rotation.x = PI / 2
	_part("standoff", sg)
	_make_cables()
	if b.gpu.id != "none":
		_make_gpu(g)
	# Dây front panel (bó dây nhỏ nhiều màu)
	var fp := Node3D.new()
	add_child(fp)
	var pfp := mount_xform * Vector3(bw - 0.03, -bh + 0.009, 0.01)
	var cols := [Color("d64545"), Color("e6e9e6"), Color("3d7be0"), Color("2b2f2e")]
	for i in cols.size():
		var o := Vector3(0, 0, i * 0.0025)
		tube(fp, [pfp + o, Vector3(pfp.x + 0.03, pfp.y - 0.012, 0.0) + o, Vector3(CASE_X - 0.03, pfp.y - 0.02, -0.03) + o, Vector3(CASE_X - 0.008, 0.44, -0.03) + o], 0.0012, cols[i])
	_part("front", fp)


func _make_cpu(g: Node3D, sock: Vector2) -> void:
	var cpu := Node3D.new()
	g.add_child(cpu)
	box(cpu, Vector3(0.04, 0.04, 0.0012), Vector3(sock.x, sock.y, 0.0049), Color("1f4d34"))
	var ihs := box(cpu, Vector3(0.034, 0.034, 0.0026), Vector3(sock.x, sock.y, 0.0067), Color("c7cbc9"), null, 0.9)
	var brand := "RYZEN" if b.cpu.name.contains("Ryzen") else ("CORE ULTRA" if b.cpu.name.contains("Ultra") else "INTEL CORE")
	label3d(ihs, brand, Vector3(0, 0.004, 0.0014), Color(0.15, 0.17, 0.16, 0.9), 0.00028)
	label3d(ihs, Game.short_name(b.cpu.name).replace("Ryzen ", "").replace("Core ", ""), Vector3(0, -0.004, 0.0014), Color(0.15, 0.17, 0.16, 0.9), 0.00022)
	_part("cpu", cpu)


func _make_ram(g: Node3D) -> void:
	var rg := Node3D.new()
	g.add_child(rg)
	var slots: int = int(b.mobo.slots)
	var idx: Array = [0, 1, 2, 3] if b.ram.sticks == 4 else ([1, 3] if slots == 4 and b.ram.sticks == 2 else ([1 if slots == 4 else 0] if b.ram.sticks == 1 else [0, 1]))
	for i in idx:
		var x := _ram_x(i)
		box(rg, Vector3(0.0012, 0.128, 0.03), Vector3(x, -0.085, 0.022), Color("1d5a3c"))
		for s in [-1, 1]:
			var hs := box(rg, Vector3(0.0022, 0.13, 0.032), Vector3(x + s * 0.0018, -0.085, 0.024), Color("2a2e33"), null, 0.5)
			box(hs, Vector3(0.0003, 0.11, 0.004), Vector3(s * 0.00125, 0, -0.004), UI.ACCENT)
		box(rg, Vector3(0.0058, 0.124, 0.004), Vector3(x, -0.085, 0.042), null, _rgb)
	_part("ram", rg)


func _make_storage(g: Node3D) -> void:
	if b.storage.kind == "nvme":
		var ssd := Node3D.new()
		var m2 := _m2_pos()
		ssd.position = Vector3(m2.x, m2.y, 0.0035)
		g.add_child(ssd)
		box(ssd, Vector3(0.08, 0.022, 0.0012), Vector3.ZERO, Color("16301f"))
		box(ssd, Vector3(0.018, 0.012, 0.0014), Vector3(-0.022, 0, 0.0012), Color("111312"))
		box(ssd, Vector3(0.018, 0.012, 0.0014), Vector3(0.002, 0, 0.0012), Color("111312"))
		box(ssd, Vector3(0.008, 0.008, 0.0012), Vector3(0.024, 0, 0.0011), Color("111312"))
		if b.storage.get("gen5", false):
			var hs := box(ssd, Vector3(0.078, 0.022, 0.006), Vector3(0, 0, 0.004), C_HEATSINK, null, 0.7)
			for i in 9:
				box(hs, Vector3(0.0015, 0.022, 0.003), Vector3(-0.034 + i * 0.0085, 0, 0.004), Color("2d3331"))
		label3d(ssd, "NVMe " + Game.cap_size(b.storage.size), Vector3(0.003, 0, 0.0025 if not b.storage.get("gen5", false) else 0.0072), Color(1, 1, 1, 0.85), 0.00035)
		_part("storage", ssd)
	else:
		var hdd: bool = b.storage.kind == "hdd"
		var drive := Node3D.new()
		drive.position = Vector3(0.13, 0.03 if hdd else 0.012, 0.0)
		add_child(drive)
		if hdd:
			box(drive, Vector3(0.147, 0.026, 0.1), Vector3.ZERO, Color("8b918e"), null, 0.7)
			var lbl := box(drive, Vector3(0.09, 0.0004, 0.07), Vector3(0.01, 0.0132, 0), Color("e8e8e2"))
			var hl := label3d(lbl, "HDD " + Game.cap_size(b.storage.size), Vector3(0, 0.0003, 0), Color(0.1, 0.1, 0.1), 0.0005)
			hl.rotation.x = -PI / 2
		else:
			box(drive, Vector3(0.1, 0.007, 0.07), Vector3.ZERO, Color("2a2f2e"), null, 0.4)
			var top := label3d(drive, "SSD SATA", Vector3(0, 0.0037, 0), Color(1, 1, 1, 0.85), 0.0005)
			top.rotation.x = -PI / 2
		_part("storage", drive)
	_add_target("bay", self, Vector3(0.17, 0.06, 0.12), Vector3(0.13, 0.03, 0.0))


func _make_cooler(g: Node3D, sock: Vector2) -> void:
	var cg := Node3D.new()
	g.add_child(cg)
	var fin_mat := pm(Color("c3c8c5"), 0.85, 0.35)
	if b.cooler.type == "air":
		var h: float = b.cooler.height / 1000.0
		box(cg, Vector3(0.04, 0.04, 0.006), Vector3(sock.x, sock.y, 0.0095), C_COPPER, null, 0.9)    # đế đồng
		if h < 0.09:
			# Tản thấp: khối lá tản dọc + quạt thổi xuống
			var body := Node3D.new()
			body.position = Vector3(sock.x, sock.y, 0.012)
			cg.add_child(body)
			var fh := h - 0.03
			for i in 15:
				box(body, Vector3(0.0008, 0.092, fh), Vector3(-0.042 + i * 0.006, 0, fh / 2), null, fin_mat)
			var f := fan(cg, 0.092, 0.015, true)
			f.position = Vector3(sock.x, sock.y, 0.012 + fh + 0.008)
			f.rotation.x = PI / 2
		else:
			# Tản tháp: ống đồng đi lên, chồng lá tản song song với mainboard, quạt bên hông
			var dual: bool = b.cooler.id == "dual"
			var towers := [-0.032, 0.04] if dual else [0.0]
			var depth := 0.045 if dual else 0.052
			var tw := 0.125 if not dual else 0.14
			for tx in towers:
				var pipes := 6 if b.cooler.id == "tower6" else 4
				for p in pipes:
					var pz := cyl(cg, 0.0028, h - 0.015, Vector3(sock.x + tx - 0.012 + (p % 2) * 0.024, sock.y - 0.03 + p * (0.06 / maxf(pipes - 1, 1)), 0.012 + (h - 0.015) / 2), C_COPPER, 0.9)
					pz.rotation.x = PI / 2
				var n := int((h - 0.04) / 0.0042)
				for i in n:
					box(cg, Vector3(depth, tw, 0.0006), Vector3(sock.x + tx, sock.y, 0.036 + i * 0.0042), null, fin_mat)
				var cap := box(cg, Vector3(depth + 0.002, tw + 0.002, 0.003), Vector3(sock.x + tx, sock.y, h - 0.003), Color("8c9390"), null, 0.85)
				box(cap, Vector3(depth * 0.6, 0.004, 0.0006), Vector3(0, 0, 0.0018), UI.ACCENT)
			var fx := sock.x + (0.004 if dual else depth / 2 + 0.0135)
			var f2 := fan(cg, 0.12, 0.025, true)
			f2.position = Vector3(fx, sock.y, 0.036 + (h - 0.04) / 2)
			f2.rotation.z = PI / 2
			if dual:
				var f3 := fan(cg, 0.12, 0.025, true)
				f3.position = Vector3(sock.x + 0.04 + depth / 2 + 0.0135, sock.y, 0.036 + (h - 0.04) / 2)
				f3.rotation.z = PI / 2
		_part("cooler", cg)
	else:
		# Đầu bơm AIO có vòng đèn
		var pump := cyl(cg, 0.033, 0.032, Vector3(sock.x, sock.y, 0.026), Color("1b1f1e"), 0.3, 32)
		pump.rotation.x = PI / 2
		cyl(pump, 0.026, 0.0335, Vector3.ZERO, Color("0f1211"), 0.2, 32)
		torus(pump, 0.026, 0.029, Vector3(0, 0.0168, 0), null, _rgb)
		_part("cooler", cg)
		# Radiator dưới nóc case (thuộc case, không thuộc mainboard)
		var rad_mm: int = int(b.cooler.rad)
		var rl: float = rad_mm / 1000.0 + 0.02
		var rad := Node3D.new()
		rad.position = Vector3(0.02, CASE_H - 0.03, 0.02)
		add_child(rad)
		box(rad, Vector3(rl, 0.027, 0.125), Vector3.ZERO, Color("15191a"))
		var core := StandardMaterial3D.new()
		core.albedo_texture = _fin_texture()
		core.uv1_scale = Vector3(rl / 0.01, 1, 1)
		core.roughness = 0.6
		quad(rad, Vector2(rl - 0.02, 0.023), Transform3D(Basis(), Vector3(0, 0, 0.0628)), core)
		var fan_size := 0.14 if rad_mm == 280 else 0.12
		var count := maxi(1, int(round(rad_mm / (fan_size * 1000.0))))
		for i in count:
			var f := fan(rad, fan_size - 0.004, 0.025, true)
			f.position = Vector3(-rl / 2 + 0.01 + fan_size / 2 + i * fan_size, -0.027, 0)
		var pump_world := mount_xform * Vector3(sock.x, sock.y, 0.04)
		var rp := rad.position
		for k in [-1, 1]:
			tube(self, [pump_world + Vector3(0.014 * k, 0, 0), pump_world + Vector3(0.014 * k + 0.01, 0.03, 0.03), Vector3(rp.x + rl / 2 - 0.04 - k * 0.01, rp.y - 0.05, rp.z + 0.04), Vector3(rp.x + rl / 2 - 0.04 - k * 0.01, rp.y - 0.014, rp.z + 0.03)], 0.0055, Color("15191a"))
		nodes["radiator"] = rad
		rad.visible = false
		_add_target("radiator", self, Vector3(rl + 0.02, 0.06, 0.14), rp - Vector3(0, 0.01, 0))


func _make_psu() -> void:
	var sfx: bool = b.psu.get("form", "ATX") == "SFX"
	var size := Vector3(0.125, 0.063, 0.1) if sfx else Vector3(0.15, 0.086, 0.14)
	var psu := Node3D.new()
	psu.position = Vector3(-CASE_X + 0.012 + size.x / 2, 0.006 + size.y / 2, -0.01)
	add_child(psu)
	box(psu, size, Vector3.ZERO, Color("1c201f"), null, 0.3)
	# Nhãn dán bên hông
	var sticker := box(psu, Vector3(size.x * 0.7, size.y * 0.6, 0.0006), Vector3(0, 0, size.z / 2 + 0.0003), Color("dfe2de"))
	label3d(sticker, "%dW" % b.psu.watt, Vector3(0, 0.006, 0.0005), Color(0.1, 0.12, 0.11), 0.0008)
	label3d(sticker, String(b.psu.eff).to_upper(), Vector3(0, -0.01, 0.0005), Color(0.35, 0.3, 0.1) if b.psu.tier != "D" else Color(0.5, 0.1, 0.1), 0.00035)
	# Cổng cắm dây modular ở mặt trước nguồn
	if b.psu.modular:
		for i in 5:
			box(psu, Vector3(0.0012, 0.008, 0.012), Vector3(size.x / 2 + 0.0006, -0.02 + (i % 3) * 0.015, -0.03 + int(i / 3.0) * 0.03), Color("0c0e0d"))
	_part("psu", psu)
	_add_target("psu", self, size + Vector3(0.02, 0.02, 0.02), psu.position)


func _make_cables() -> void:
	# Dây 24-pin (bó dẹt) và dây 8-pin CPU, bọc lưới màu trắng
	var cab := Node3D.new()
	add_child(cab)
	var top_psu := Vector3(-CASE_X + 0.09, 0.11, 0.03)
	var p24 := mount_xform * Vector3(bw - 0.008, -0.1, 0.012)
	for i in 4:
		var o := Vector3(0, i * 0.009 - 0.0135, 0)
		tube(cab, [top_psu + Vector3(0.0, 0, i * 0.004), Vector3(p24.x + 0.035, 0.13 + i * 0.006, 0.035), Vector3(p24.x + 0.03, p24.y + o.y, 0.012), p24 + o + Vector3(0.004, 0, 0)], 0.0034, C_SLEEVE)
	var peps := mount_xform * Vector3(0.025, -0.01, 0.012)
	for i in 2:
		var o2 := Vector3(i * 0.006 - 0.003, 0, 0)
		tube(cab, [top_psu + Vector3(-0.06, 0, -0.04) + o2, Vector3(-CASE_X + 0.02, 0.2, -0.065) + o2, Vector3(-CASE_X + 0.02, peps.y + 0.025, -0.065) + o2, peps + Vector3(0, 0.004, 0) + o2], 0.0028, C_SLEEVE)
	_part("cables", cab)


func _make_gpu(g: Node3D) -> void:
	var gl: float = b.gpu.len / 1000.0
	var gg := Node3D.new()
	g.add_child(gg)
	var gy := _pcie_y() - 0.03
	var cx := 0.01 + gl / 2
	# Vỏ tản (shroud), backplate phía trên, mép PCB và các nét trang trí
	box(gg, Vector3(gl, 0.04, 0.122), Vector3(cx, gy - 0.003, 0.068), C_SHROUD, null, 0.3)
	box(gg, Vector3(gl - 0.004, 0.004, 0.116), Vector3(cx, gy + 0.019, 0.066), Color("3a3f44"), null, 0.7)
	box(gg, Vector3(gl - 0.01, 0.0018, 0.11), Vector3(cx, gy + 0.0162, 0.066), Color("1d4a35"))
	box(gg, Vector3(gl * 0.92, 0.0035, 0.004), Vector3(cx, gy + 0.013, 0.1285), UI.ACCENT)
	box(gg, Vector3(gl * 0.5, 0.0016, 0.004), Vector3(cx, gy + 0.0215, 0.1), null, _rgb)
	# Ke chặn PCIe kim loại ở lưng case, có cổng xuất hình
	var br := box(gg, Vector3(0.0016, 0.06, 0.12), Vector3(0.002, gy, 0.064), C_METAL, null, 0.85)
	for i in 4:
		box(br, Vector3(0.0018, 0.008, 0.014), Vector3(0, -0.012, -0.04 + i * 0.022), Color("101312"))
	# Quạt hướng xuống dưới
	var n := 3 if gl > 0.28 else 2
	var fs := minf(0.088, (gl - 0.02) / n)
	for i in n:
		var f := fan(gg, fs, 0.012, false, 9)
		f.position = Vector3(0.01 + gl / (n * 2.0) * (2 * i + 1), gy - 0.0235, 0.068)
	label3d(gg, Game.short_name(b.gpu.name), Vector3(cx - 0.03, gy - 0.004, 0.1291), Color(1, 1, 1, 0.85), 0.0006)
	_part("gpu", gg)
	# Đầu cắm nguồn trên mép ngoài của card và dây nguồn VGA
	var conn_local := Vector3(0.01 + gl - 0.05, gy + 0.004, 0.129)
	var plugs: int = 1 if b.gpu.hpwr else maxi(1, int(b.gpu.pin8))
	if b.gpu.hpwr or b.gpu.pin8 > 0:
		for i in plugs:
			box(gg, Vector3(0.018, 0.009, 0.004), conn_local + Vector3(-i * 0.022, 0, 0.0), Color("0e1110"))
		var gp := Node3D.new()
		add_child(gp)
		for i in plugs:
			var conn := mount_xform * (conn_local + Vector3(-i * 0.022, 0, 0.002))
			var start := Vector3(-CASE_X + 0.1 + i * 0.01, 0.11, 0.06)
			tube(gp, [start, Vector3(conn.x - 0.02, 0.13, 0.085), Vector3(conn.x, conn.y - 0.01, conn.z + 0.03), conn + Vector3(0, 0, 0.004)], 0.0042, C_SLEEVE)
		_part("gpupower", gp)
		_add_target("gpupower", g, Vector3(0.06 + (plugs - 1) * 0.022, 0.03, 0.04), conn_local + Vector3(-(plugs - 1) * 0.011, 0, 0))


func _hole_positions() -> Array:
	var pts := [Vector2(0.007, -0.007), Vector2(bw - 0.007, -0.007), Vector2(0.007, -bh + 0.007), Vector2(bw - 0.007, -bh + 0.007)]
	if bw > 0.2:
		pts += [Vector2(bw / 2, -0.007), Vector2(bw / 2, -bh / 2), Vector2(0.007, -bh / 2), Vector2(bw - 0.007, -bh / 2)]
	return pts


## Xoay trụ 90° để trục nằm vuông góc với mặt mainboard.
func _rx(n: Node3D) -> Node3D:
	n.rotation.x = PI / 2
	return n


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
			for f in extra_fans:
				_show(f, animate)
			for gh in fan_ghosts:
				gh.visible = false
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
	var on_board := n.get_parent() == board_group
	n.position = end + (Vector3(0, 0, 0.12) if on_board else Vector3(0, 0.12, 0))
	var base_scale := n.scale
	n.scale = base_scale * 0.85
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", end, 0.55)
	tw.tween_property(n, "scale", base_scale, 0.55)


# ============================ Vùng nhấp ============================

func _add_target(id: String, parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _target_mat
	mi.position = pos
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


# ============================ Vân bề mặt tạo bằng thuật toán ============================

## Đường mạch đồng, lỗ via và khung in lụa trên mainboard.
static func _pcb_texture() -> ImageTexture:
	if _tex.has("pcb"):
		return _tex.pcb
	var w := 512
	var h := 640
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color("173f35"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var trace := Color("1f5545")
	for i in 420:
		var x := rng.randi_range(0, w - 1)
		var y := rng.randi_range(0, h - 1)
		var seg := rng.randi_range(18, 120)
		if rng.randf() < 0.5:
			img.fill_rect(Rect2i(x, y, seg, 2), trace)
			img.fill_rect(Rect2i(x + seg - 2, y - 2, 5, 5), Color("3b7a63"))
		else:
			img.fill_rect(Rect2i(x, y, 2, seg), trace)
			img.fill_rect(Rect2i(x - 2, y + seg - 2, 5, 5), Color("3b7a63"))
	var silk := Color("9fb8ad")
	for i in 14:
		var r := Rect2i(rng.randi_range(0, w - 60), rng.randi_range(0, h - 40), rng.randi_range(20, 60), rng.randi_range(10, 40))
		img.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 1), silk)
		img.fill_rect(Rect2i(r.position.x, r.end.y, r.size.x, 1), silk)
		img.fill_rect(Rect2i(r.position.x, r.position.y, 1, r.size.y), silk)
		img.fill_rect(Rect2i(r.end.x, r.position.y, 1, r.size.y + 1), silk)
	img.generate_mipmaps()
	_tex.pcb = ImageTexture.create_from_image(img)
	return _tex.pcb


## Lưới kim loại đục lỗ (mặt trước case, nắp che nguồn).
static func _perf_texture() -> ImageTexture:
	if _tex.has("perf"):
		return _tex.perf
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	img.fill(Color("343c39"))
	for y in [4, 20]:
		for x in [4, 20]:
			img.fill_rect(Rect2i(x, y, 9, 9), Color("0b0e0d"))
	for y in [12, 28]:
		for x in [12, 28]:
			img.fill_rect(Rect2i(x - 4, y - 4, 9, 9), Color("0b0e0d"))
	img.generate_mipmaps()
	_tex.perf = ImageTexture.create_from_image(img)
	return _tex.perf


## Lá tản nhôm của radiator.
static func _fin_texture() -> ImageTexture:
	if _tex.has("fin"):
		return _tex.fin
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	img.fill(Color("2a2f30"))
	for x in [0, 8]:
		img.fill_rect(Rect2i(x, 0, 3, 16), Color("717a78"))
	img.generate_mipmaps()
	_tex.fin = ImageTexture.create_from_image(img)
	return _tex.fin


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


## Vật liệu dùng chung theo màu (tránh tạo hàng nghìn vật liệu giống nhau).
func pm(c: Color, metallic := 0.0, rough := 0.6) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), metallic, rough]
	if not _mats.has(key):
		_mats[key] = mat(c, metallic, rough)
	return _mats[key]


func box(parent: Node, size: Vector3, pos: Vector3, c: Variant = null, material: Material = null, metallic := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.material_override = material if material else pm(c if c != null else Color.GRAY, metallic, 0.4 if metallic > 0 else 0.7)
	parent.add_child(mi)
	return mi


func cyl(parent: Node, r: float, h: float, pos: Vector3, c: Color, metallic := 0.0, segments := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = segments
	m.rings = 1
	mi.mesh = m
	mi.position = pos
	mi.material_override = pm(c, metallic, 0.4 if metallic > 0 else 0.65)
	parent.add_child(mi)
	return mi


func torus(parent: Node, inner: float, outer: float, pos: Vector3, c: Variant = null, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 8
	mi.mesh = m
	mi.position = pos
	mi.material_override = material if material else pm(c if c != null else Color.GRAY)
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


func quad(parent: Node, size: Vector2, xform: Transform3D, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = size
	mi.mesh = m
	mi.transform = xform
	mi.material_override = material
	parent.add_child(mi)
	return mi


## Quạt có khung vuông, vòng viền và cánh nghiêng. Trục quay là trục Y cục bộ.
func fan(parent: Node3D, size := 0.12, depth := 0.025, frame := true, blades := 7) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var r := size * 0.46
	if frame:
		var t := 0.006
		for s in [-1, 1]:
			box(g, Vector3(size, depth, t), Vector3(0, 0, s * (size / 2 - t / 2)), C_FAN)
			box(g, Vector3(t, depth, size - 2 * t), Vector3(s * (size / 2 - t / 2), 0, 0), C_FAN)
		torus(g, r, r + 0.003, Vector3(0, depth / 2 - 0.002, 0), null, _rgb)
	else:
		torus(g, r, r + 0.003, Vector3.ZERO, C_FAN)
	var rotor := Node3D.new()
	g.add_child(rotor)
	var hub := size * 0.17
	cyl(rotor, hub, depth * 0.8, Vector3.ZERO, Color("2a302e"), 0.2)
	var blade_len := r - hub
	var blade_mat := pm(C_BLADE, 0.1, 0.5)
	for i in blades:
		var ang := TAU * i / blades
		var bl := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(blade_len, 0.0016, size * 0.2)
		bl.mesh = bm
		bl.material_override = blade_mat
		var rot := Basis(Vector3.UP, ang)
		bl.transform = Transform3D(rot * Basis(Vector3.RIGHT, deg_to_rad(30)), rot * Vector3(hub + blade_len / 2, 0, 0))
		rotor.add_child(bl)
	fans.append(rotor)
	return g


## Bắt điểm theo đường cong Catmull-Rom để dây cáp uốn mềm.
static func smooth(pts: Array, steps := 6) -> Array:
	if pts.size() < 3:
		return pts
	var out: Array = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[-1])
	return out


## Dây cáp: chuỗi đoạn trụ nối các điểm trên đường cong.
func tube(parent: Node, pts: Array, r: float, c: Color) -> void:
	var m := pm(c, 0.0, 0.85)
	var path := smooth(pts)
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var e: Vector3 = path[i + 1]
		var seg_len := a.distance_to(e)
		if seg_len < 0.0001:
			continue
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = seg_len + r * 0.6
		cm.radial_segments = 8
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = m
		parent.add_child(mi)
		var up := (e - a).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		mi.transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), (a + e) / 2)


func label3d(parent: Node, text: String, pos: Vector3, c := Color(1, 1, 1, 0.7), px := 0.0005) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font_bold
	l.font_size = 32
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(l)
	return l
