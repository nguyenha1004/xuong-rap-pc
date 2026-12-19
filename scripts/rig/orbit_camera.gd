extends Camera3D
## Camera xoay quanh một điểm: kéo chuột để xoay, lăn chuột để phóng to/thu nhỏ.
## Nhấp chuột (không kéo) phát tín hiệu clicked để lắp linh kiện.

signal clicked(screen_pos: Vector2)

var target := Vector3(0, 0.24, 0)
var distance := 1.0
var yaw := deg_to_rad(8.0)
var pitch := deg_to_rad(-16.0)
var auto_rotate := false
var interactive := true
## Tỉ lệ bề ngang màn hình bị bảng giao diện bên phải che (0..1),
## dùng để dịch hình 3D sang vùng còn trống bên trái.
var panel_frac := 0.0

var _dragging := false
var _press_pos := Vector2.ZERO
var _moved := false


func _process(delta: float) -> void:
	if auto_rotate:
		yaw += delta * 0.25
	pitch = clampf(pitch, deg_to_rad(-80), deg_to_rad(10))
	distance = clampf(distance, 0.25, 2.2)
	var dir := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw))
	global_position = target + dir * distance
	look_at(target, Vector3.UP)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	h_offset = panel_frac * distance * tan(deg_to_rad(fov) / 2.0) * aspect


func _unhandled_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance *= 0.9
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance *= 1.1
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if mb.pressed:
				_dragging = true
				_moved = false
				_press_pos = mb.position
			else:
				_dragging = false
				if not _moved and mb.button_index == MOUSE_BUTTON_LEFT:
					clicked.emit(mb.position)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_press_pos) > 4:
			_moved = true
		if _moved:
			auto_rotate = false
			yaw -= mm.relative.x * 0.008
			pitch -= mm.relative.y * 0.006


## Di chuyển mượt tới điểm nhìn mới.
func focus(point: Vector3, dist: float, duration := 0.7) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "target", point, duration)
	tw.tween_property(self, "distance", dist, duration)
