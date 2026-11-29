class_name Exp2Pendulum
extends LabScene

# 手册示例二：摆钟实验室（单摆与周期）
# 结构：Pivot(StaticBody2D 锚点) + Bob(RigidBody2D 摆锤) + PinJoint2D。
# 摆锤是远小于摆长的圆球（点质量），保证 T = 2π√(L/g) 与课本一致；
# 周期用"最低点速度换号 = 半个周期"计数，取累计平均。

const PIVOT := Vector2(320, 80)
const BOB_R := 12.0

var pivot: StaticBody2D
var bob: RigidBody2D
var joint: PinJoint2D

var t := 0.0
var t_start := 0.0
var half_count := 0
var last_theta_sign := 0.0
var measured_t := 0.0


func _build_world() -> void:
	title = "摆钟实验室"
	add_param("摆长 L", 200.0, 80.0, 380.0, 10.0, "%dpx", [], func() -> void: reset())
	add_param("质量 m", 1.0, 1.0, 10.0, 1.0, "%dkg", [], func() -> void: reset())
	add_param("阻尼", 0.0, 0.0, 0.30, 0.01, "%.2f", [], func() -> void: reset())
	add_param("摆角", 20.0, 10.0, 60.0, 5.0, "%d°", [], func() -> void: reset())

	pivot = StaticBody2D.new()
	pivot.position = PIVOT
	add_child(pivot)

	bob = solid_ball(PIVOT + Vector2(0, param_value(0)), BOB_R, param_value(1), Color("8ab8f0"))
	bob.gravity_scale = 1.0
	bob.linear_damp = param_value(2)
	bob.physics_material_override.bounce = 0.0
	bob.physics_material_override.friction = 0.0

	joint = PinJoint2D.new()
	joint.position = PIVOT
	joint.node_a = pivot.get_path()
	joint.node_b = bob.get_path()
	add_child(joint)

	accept_toggles_pause = true
	reset()


func reset() -> void:
	super()
	t = 0.0
	t_start = 0.0
	half_count = 0
	measured_t = 0.0
	last_theta_sign = 0.0
	if bob == null:
		return
	bob.freeze = true
	var a0 := deg_to_rad(param_value(3))
	bob.position = PIVOT + Vector2(sin(a0), cos(a0)) * param_value(0)
	bob.linear_velocity = Vector2.ZERO
	bob.mass = param_value(1)
	bob.linear_damp = param_value(2)
	bob.freeze = false


func step(delta: float) -> void:
	t += delta
	# 数"最低点穿越"：摆角 θ（相对竖直方向）过零 = 过最低点 = 半个周期。
	# θ 在两极处同号，只在最低点变号，所以不需要幅度门限。
	# （不能用 vy 翻转：vy 恰好在最低点过 0，幅度门限会把真穿越全挡掉。）
	var theta := atan2(bob.position.x - PIVOT.x, bob.position.y - PIVOT.y)
	var s := signf(theta)
	if last_theta_sign != 0.0 and s != last_theta_sign:
		half_count += 1
		if half_count == 1:
			t_start = t  # 首次穿越在 T/4 时刻，从这里锚定，消除系统偏差
		elif half_count >= 5:
			# 两次穿越间隔半个周期
			measured_t = (t - t_start) * 2.0 / (half_count - 1)
	last_theta_sign = s


func get_readout() -> String:
	var l_m := param_value(0) / PPM
	var theory := TAU * sqrt(l_m / 9.8)
	var lines := PackedStringArray()
	if paused:
		lines.append("已暂停（空格 继续）")
	lines.append("已摆 %d 次" % int(half_count / 2.0))
	lines.append("测得 T = %s" % ("--      " if measured_t <= 0.0 else "%.3f s" % measured_t))
	lines.append("理论 T = %.3f s" % theory)
	lines.append("----------")
	lines.append("摆长 = %.2f m" % l_m)
	lines.append("质量 = %d kg" % int(param_value(1)))
	lines.append("阻尼 = %.2f" % param_value(2))
	return "\n".join(lines)


func _draw() -> void:
	# 悬挂横梁
	draw_line(PIVOT + Vector2(-50, 0), PIVOT + Vector2(50, 0), UIKit.LINE, 4.0)
	for i in range(5):
		var hx := PIVOT.x - 40 + i * 20
		draw_line(Vector2(hx, PIVOT.y - 8), Vector2(hx + 8, PIVOT.y), UIKit.LINE, 2.0)
	# 摆线
	draw_line(PIVOT, bob.position, Color("8fa0b8"), 1.5)
	draw_circle(PIVOT, 5.0, UIKit.GOLD)
	# 竖直参考虚线
	for i in range(7):
		draw_line(PIVOT + Vector2(0, 16 + i * 20), PIVOT + Vector2(0, 28 + i * 20),
				Color("33445e88"), 1.0)
	# 摆角弧线（让"摆角"看得见）
	var bob_angle := (bob.position - PIVOT).angle()
	if absf(bob_angle - PI / 2.0) > 0.02:
		draw_arc(PIVOT, 60.0, minf(bob_angle, PI / 2.0), maxf(bob_angle, PI / 2.0),
				24, UIKit.RED, 2.0)
	# 尺度标尺：1m（x=405，避开右侧读数面板和摆锤最大摆幅）
	draw_line(Vector2(405, PIVOT.y), Vector2(405, PIVOT.y + PPM), UIKit.LINE, 1.0)
	draw_line(Vector2(401, PIVOT.y + PPM), Vector2(409, PIVOT.y + PPM), UIKit.LINE, 1.0)
	draw_string(ui.font(11), Vector2(411, PIVOT.y + PPM / 2.0 + 4), "1m",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.MUTED)
