extends SceneTree
## Kiểm tra tự động: chơi hết một lượt game với nhiều cấu hình khác nhau.
## Chạy:  godot --path . -s tests/smoke_test.gd
## Thêm  -- --shots  để lưu ảnh chụp màn hình vào thư mục tests/screenshots/.

var shots := false
var failures: Array = []


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	change_scene_to_file("res://scenes/main.tscn")
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(file: String) -> void:
	if not shots:
		return
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/screenshots"))
	root.get_texture().get_image().save_png("res://tests/screenshots/%s.png" % file)


func _run() -> void:
	await _wait(0.6)
	var game := root.get_node("Game")
	var main := current_scene
	await _shot("1-mission")

	var builds := [
		["aaa", {"cpu": "r5-7600", "mobo": "b650", "ram": "d5-32", "gpu": "9070xt", "storage": "g4-1t", "cooler": "tower", "psu": "750g", "case": "mesh"}, true],
		["free", {"cpu": "r5-8600g", "mobo": "b650i", "ram": "d5-32", "gpu": "3050", "storage": "g4-1t", "cooler": "aio280", "psu": "sfx850", "case": "itx20"}, false],
		["free", {"cpu": "r9-9950x3d", "mobo": "x870e", "ram": "d5-128", "gpu": "5090", "storage": "g5-2t", "cooler": "aio360", "psu": "1200p", "case": "full"}, false],
		["office", {"cpu": "i5-12400f", "mobo": "b760d4", "ram": "d4-16x1", "gpu": "b570", "storage": "hdd1", "cooler": "basic", "psu": "550b", "case": "matx"}, false],
		["office", {"cpu": "r5-8500g", "mobo": "a620", "ram": "d5-16", "gpu": "none", "storage": "sata512", "cooler": "box", "psu": "450w", "case": "office"}, false],
	]
	for item in builds:
		var mission: Dictionary = game.missions.filter(func(x): return x.id == item[0])[0]
		game.mission = mission
		game.selected = item[1].duplicate()
		game.answers.clear()
		game.step_index = 0
		var b: Dictionary = game.build()
		var errs: Array = game.check(b).filter(func(i): return i.lvl == "err")
		if not errs.is_empty():
			failures.append("%s: còn lỗi tương thích %s" % [item[1].cpu, errs.map(func(i): return i.msg)])
			continue
		var first: bool = item[2]
		game.go("picker")
		await _wait(0.3)
		if first:
			await _shot("2-picker")
		game.go("assembly")
		await _wait(0.3)
		var steps: Array = StepBuilder.build(b)
		for i in steps.size():
			var st: Dictionary = steps[i]
			var scr = main.screen
			var ok_i := -1
			for k in 3:
				if st.opts[k].ok:
					ok_i = k
			if i == 1:
				scr._answer((ok_i + 1) % 3)   # cố tình trả lời sai một lần
				if first:
					await _shot("3-asm-wrong")
			scr._answer(ok_i)
			if st.target != "":
				await _wait(0.9)                # chờ camera di chuyển tới vùng cần lắp
				if first and st.id in ["cpu", "gpu"]:
					await _shot("4-asm-target-" + st.id)
				var node: Node3D = main.rig.targets[st.target].node
				var pos: Vector2 = main.cam.unproject_position(node.global_position)
				if not main.rig.try_click(main.cam, pos):
					failures.append("%s / bước %s: nhấp vào vùng sáng không trúng" % [item[1].cpu, st.id])
					scr._on_target_clicked()
				await _wait(0.6)
				if first and st.id in ["mobo", "gpu"]:
					await _shot("5-asm-done-" + st.id)
			if not game.answers[st.id].done:
				failures.append("%s / bước %s chưa hoàn thành" % [item[1].cpu, st.id])
			scr._next()
			await process_frame
		if main.current != "result":
			failures.append("%s: không tới màn hình kết quả" % item[1].cpu)
		await _wait(0.3)
		var r: Dictionary = game.score()
		print("OK  %-22s %2d bước  hạng %s (%d điểm)" % [b.cpu.name, steps.size(), r.grade, r.points])
		if first:
			await _shot("6-result")
	game.learn_id = "cpu"
	game.go("learn")
	await _wait(0.4)
	await _shot("7-learn")
	if failures.is_empty():
		print("TẤT CẢ ĐỀU ĐẠT")
	else:
		for f in failures:
			print("LỖI: ", f)
	quit(1 if not failures.is_empty() else 0)
