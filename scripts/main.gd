extends Node
## Điều phối các màn hình. Mỗi màn hình là một Control dựng giao diện bằng code.
## Thế giới 3D (World) luôn tồn tại; màn hình nào cần thì cho hiện.

const SCREENS := {
	"mission": preload("res://scripts/screens/mission_screen.gd"),
	"picker": preload("res://scripts/screens/picker_screen.gd"),
	"assembly": preload("res://scripts/screens/assembly_screen.gd"),
	"result": preload("res://scripts/screens/result_screen.gd"),
	"learn": preload("res://scripts/screens/learn_screen.gd"),
}

@onready var root: Control = $UI/Root
@onready var world: Node3D = $World
@onready var rig: Node3D = $World/Rig
@onready var cam: Camera3D = $World/Camera

var screen: Control
var current := ""


func _ready() -> void:
	root.theme = UI.make_theme()
	Game.screen_requested.connect(show_screen)
	cam.clicked.connect(func(pos): rig.try_click(cam, pos))
	show_screen("mission")


func show_screen(screen_name: String) -> void:
	if screen:
		screen.queue_free()
	current = screen_name
	cam.panel_frac = 0.0
	cam.auto_rotate = false
	cam.interactive = true
	rig.hide_target()
	screen = SCREENS[screen_name].new()
	screen.set("main", self)
	screen.name = screen_name.capitalize()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Mô hình trưng bày ở màn hình chính: một cấu hình mẫu đã lắp hoàn chỉnh.
func show_showcase() -> void:
	var demo := Game.build({"cpu": "r5-7600", "mobo": "b650", "ram": "d5-32", "gpu": "9070xt",
		"storage": "g4-1t", "cooler": "tower", "psu": "750g", "case": "mesh"})
	rig.setup(demo, ["cpu", "ram", "storage", "cooler", "mobo", "psu", "cables", "gpu", "gpupower", "front", "fans", "post"])
	cam.target = Vector3(0, 0.23, 0)
	cam.distance = 1.05
	cam.auto_rotate = true
	world.visible = true
