extends SceneTree

# 自动截图：开窗运行 App，依次进入菜单/知识卡/五个实验，
# 各在最佳时刻抓取视口并保存 PNG（README 用）。
# 运行：godot4 --path <项目> --script res://tools/capture.gd
# 输出：docs/img/*.png（项目内，随仓库提交）

const OUT_DIR := "D:/r36s-demo-main/phy-buddy/docs/img"


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	var app: Control = load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await _wait(20)
	await _shot("menu.png")

	# 逐个实验：进门先拍知识卡，关卡做实验再拍画面
	var shots := [
		{"i": 0, "name": "exp1", "card": true, "frames": 0},
		{"i": 1, "name": "exp2", "card": false, "frames": 560},
		{"i": 2, "name": "exp3", "card": false, "frames": 110},
		{"i": 3, "name": "exp4", "card": false, "frames": 200},
		{"i": 4, "name": "exp5", "card": false, "frames": 250},
	]
	for s: Dictionary in shots:
		app._open_experiment(int(s["i"]))
		await _wait(12)
		if bool(s["card"]):
			await _shot(s["name"] + "-card.png")
		app._close_card()
		await _wait(5)
		var exp: LabScene = app.exp
		if s["name"] == "exp1":
			# 调初速到 650 让苹果正中果筐（理论射程 431px，落点 495 ∈ 筐区 458..502）
			exp.params[1]["value"] = 650.0
			exp._refresh_param_rows()
			await _wait(5)
			exp.primary_action()
			var guard := 0
			while exp.launching and guard < 300:
				await physics_frame
				guard += 1
			await _wait(20)
		elif s["name"] == "exp3":
			exp.primary_action()
			await _wait(int(s["frames"]))
		else:
			await _wait(int(s["frames"]))
		await _shot(s["name"] + ".png")
		app._close_experiment()
		await _wait(8)

	print("captures done -> ", OUT_DIR)
	quit(0)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR.path_join(filename))
	print("saved ", filename, " ", img.get_size())
