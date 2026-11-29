extends SceneTree

# 自动验算：实例化五个实验，各跑数百物理帧，实测 vs 手册理论值。
# 运行：godot4 --headless --path <项目> --script res://tools/verify.gd
# 结果写 .build/phy-verify.log；有任何 FAIL 退出码 1。
# 口径：100px = 1m，g = 980 px/s²。

const LOG_PATH := "D:/r36s-demo-main/.build/phy-verify.log"
const TOL := 0.05  # 默认容差 5%

var log_lines := PackedStringArray()
var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	await _check_exp1()
	await _check_exp2()
	await _check_exp3()
	await _check_exp4()
	await _check_exp5()
	_finish()


func _log(line: String) -> void:
	log_lines.append(line)
	print(line)


func _load_exp(path: String) -> LabScene:
	var exp: LabScene = load(path).new()
	exp.setup_experiment(null, UIKit.new())
	root.add_child(exp)
	await physics_frame
	return exp


func _drop(exp: LabScene) -> void:
	exp.queue_free()
	await physics_frame
	await physics_frame


func _check(name: String, measured: float, theory: float, tol: float = TOL) -> void:
	var err := 0.0
	if absf(theory) > 0.0001:
		err = (measured - theory) / theory * 100.0
	var ok := absf(err) <= tol * 100.0
	if not ok:
		failures += 1
	var sign_s := "+" if err >= 0.0 else ""
	var status := "PASS" if ok else "FAIL"
	_log("%s  %s  实测=%.3f  理论=%.3f  偏差=%s%.2f%%" % [
		status.rpad(4), name.rpad(22), measured, theory, sign_s, err])


func _check_exp1() -> void:
	_log("== 示例一 水果炮手（v0=600px/s, θ=45°, 地球）==")
	var exp: LabScene = await _load_exp("res://scripts/exps/Exp1Projectile.gd")
	exp.primary_action()
	var frames := 0
	while exp.launching and frames < 600:
		await physics_frame
		frames += 1
	var t_theory := 2.0 * 600.0 * sin(deg_to_rad(45.0)) / 980.0
	_check("射程(px)", exp.range_px, 600.0 * 600.0 * sin(2.0 * deg_to_rad(45.0)) / 980.0)
	_check("飞行时间(s)", exp.flight_t, t_theory)
	_check("最大高度(px)", exp.height_px,
			600.0 * 600.0 * pow(sin(deg_to_rad(45.0)), 2.0) / (2.0 * 980.0))
	await _drop(exp)


func _check_exp2() -> void:
	_log("== 示例二 摆钟（L=200px=2m, 20° 释放, 无阻尼）==")
	var exp: LabScene = await _load_exp("res://scripts/exps/Exp2Pendulum.gd")
	for i in range(700):
		await physics_frame
	_check("单摆周期(s)", exp.measured_t, TAU * sqrt(2.0 / 9.8))
	await _drop(exp)


func _check_exp3() -> void:
	_log("== 示例三 台球（1kg→3kg, v0=300px/s, e=1.0 无阻尼）==")
	var exp: LabScene = await _load_exp("res://scripts/exps/Exp3Collision.gd")
	exp.primary_action()
	for i in range(90):
		await physics_frame
	var theory_v := 2.0 * 300.0 / (1.0 + 3.0)  # 150
	_check("B球碰后速度(px/s)", exp.v2_after, theory_v, 0.08)
	_check("A球碰后速度绝对值(px/s)", -exp.v1_after, theory_v, 0.08)
	var p_after: float = exp.body_a.mass * exp.v1_after + exp.body_b.mass * exp.v2_after
	_check("碰后动量(px·kg/s)", p_after, 300.0, 0.08)
	await _drop(exp)


func _check_exp4() -> void:
	_log("== 示例四 弹簧振子（k=100, m=1, 重力开, 拉伸100px释放）==")
	var exp: LabScene = await _load_exp("res://scripts/exps/Exp4Spring.gd")
	for i in range(240):
		await physics_frame
	_check("弹簧周期(s)", exp.measured_t, TAU * sqrt(1.0 / 100.0))
	# 平衡位置：3 秒包络中点（重力开启后应停在原长下方 mg/k = 9.8px 处）
	var samples := PackedFloat64Array()
	for i in range(180):
		samples.append(exp.block.position.y)
		await physics_frame
	samples.sort()
	var n := samples.size()
	var lo := 0.0
	var hi := 0.0
	for i in range(18):
		lo += samples[i]
		hi += samples[n - 1 - i]
	_check("平衡偏移(px)", (hi + lo) / 36.0 - 240.0, 9.8, 0.2)
	await _drop(exp)


func _check_exp5() -> void:
	_log("== 示例五 太阳系（GM=4e7, r=200px, 1.0× 圆轨道）==")
	var exp: LabScene = await _load_exp("res://scripts/exps/Exp5Solar.gd")
	for i in range(400):
		await physics_frame
	_check("轨道周期(s)", exp.measured_t, TAU * sqrt(200.0 * 200.0 * 200.0 / 4.0e7), 0.04)
	_check("轨道半径(px)", exp.planet.position.distance_to(Vector2(320, 240)), 200.0, 0.04)
	await _drop(exp)


func _finish() -> void:
	_log("")
	_log("合计 FAIL %d 项" % failures)
	var f := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(log_lines) + "\n")
		f.close()
	_log("日志已写入 %s" % LOG_PATH)
	quit(1 if failures > 0 else 0)
