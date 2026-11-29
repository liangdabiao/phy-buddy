class_name CardData
extends RefCounted

# 简版知识卡：内容全部提炼自《利用Godot学物理》手册第四章，
# 口径统一 100px = 1m、g = 9.8 m/s²（980 px/s²）。

const GOLDC := "#f0c674"
const GREENC := "#7dd3a8"
const BLUEC := "#8ab8f0"
const MUTEDC := "#8fa0b8"


static func card_for(script_file: String) -> Dictionary:
	match script_file:
		"Exp1Projectile.gd":
			return CARD1
		"Exp2Pendulum.gd":
			return CARD2
		"Exp3Collision.gd":
			return CARD3
		"Exp4Spring.gd":
			return CARD4
		"Exp5Solar.gd":
			return CARD5
	return {}


static func to_bbcode(card: Dictionary) -> String:
	var out := ""
	out += "[color=%s][b]%s[/b][/color]\n" % [GOLDC, card["title"]]
	out += "[color=%s]学习目标[/color]  %s\n" % [GREENC, card["goal"]]
	out += "[color=%s]核心公式[/color]  %s\n" % [BLUEC, card["formulas"]]
	out += "[color=%s]拧一拧[/color]\n%s\n" % [GOLDC, card["tune"]]
	out += "[color=%s]理论值对照[/color]\n%s\n" % [GREENC, card["theory"]]
	out += "[color=%s]想一想[/color]\n%s\n" % [BLUEC, card["think"]]
	out += "[color=%s]知识拓展[/color]  %s" % [MUTEDC, card["note"]]
	return out


const CARD1 := {
	"title": "示例一 · 水果炮手（抛体运动）",
	"goal": "理解水平与竖直方向运动的独立性；能用公式预测落点，接受 3% 以内偏差。",
	"formulas": "vx = v0·cosθ，vy0 = v0·sinθ；射程 X = v0²·sin2θ/g；最高 h = v0²·sin²θ/(2g)",
	"tune": "θ=30°/45°/60°（v0=600）→ 射程 318/367/318px：互余两角射程相等\nv0 加倍 → 射程变 4 倍（X 与 v0² 成正比）\n换星球：月球 1.62 / 火星 3.71 / 木星 24.8 m/s²\n按 C 导出轨迹 CSV，可用 GeoGebra 拟合抛物线",
	"theory": "v0=600px/s、θ=45°、地球：飞行 0.87s，射程 3.67m（367px），最高 0.92m（92px）",
	"think": "L1  如果把 g 调成 0，苹果会停在半空吗？\nL3  30° 与 60° 射程一样——你怎么证明不是碰巧？\nL4  现实中 45° 不是最远：打开空气阻力（线性阻尼），最优点掉到哪？",
	"note": "伽利略指出抛体是两种运动的叠加。屏幕 y 轴向下，所以向上飞的速度必须写负数。",
}

const CARD2 := {
	"title": "示例二 · 摆钟实验室（单摆）",
	"goal": "发现单摆周期只与摆长有关、与质量和小角度振幅无关；理解\"小角近似\"是公式的适用条件。",
	"formulas": "T = 2π√(L/g)（小角近似）；摆角大时实测 T 偏大 2%~8%",
	"tune": "摆长 L：100→200→400px，看 T 是不是 √2 倍关系\n质量 m：1→10，T 一动不动（全班\"啊？\"时刻）\n摆角：10°→60°，实测 T 慢慢偏离理论值\n阻尼 0→0.3：振幅衰减，周期几乎不变",
	"theory": "L=100px(1m) → 2.01s；L=200px → 2.84s；L=400px → 4.01s（理论 T = 2π√(L/g)）",
	"think": "L1  摆锤换重一点，摆会变快吗？\nL3  \"振幅不影响周期\"——你怎么证明不是碰巧？\nL4  摆角 60° 时公式为什么开始骗人？",
	"note": "伽利略看教堂吊灯发现等时性，后来有了摆钟。机械钟调快慢，调的就是摆长。",
}

const CARD3 := {
	"title": "示例三 · 台球验算师（动量守恒）",
	"goal": "用数据验证碰撞前后 m1v1+m2v2 不变；区分弹性碰撞与完全非弹性碰撞。",
	"formulas": "动量 p = mv；一维弹性正碰 v1' = (m1-m2)·v0/(m1+m2)，v2' = 2m1·v0/(m1+m2)",
	"tune": "B质量=1：A 停下，B 以 3m/s 走（等质量交换速度）\nB质量=3：A 以 -1.5m/s 反弹，B +1.5m/s\n反弹 e 调 0（完全非弹性）：两球同速走，动量仍守恒、动能大减——看 Ek 行\n阻尼调\"开\"：偏差跳出百分之几——误差从哪来的讨论开始",
	"theory": "v0=3m/s：1撞1 → 前后 p 都是 300；1撞3 → v1'=-150、v2'=+150，p=300 不变",
	"think": "L3  动量守恒了，动能也守恒吗？现场算 mv²/2 之和。\nL4  汽车保险杠要硬(e大)还是要软(e小)？看冲击数据再下结论。",
	"note": "台球接近弹性碰撞；汽车溃缩区故意做成非弹性来吸能。动量守恒 ≠ 动能守恒。",
}

const CARD4 := {
	"title": "示例四 · 弹簧振子（胡克定律）",
	"goal": "理解 F=-kx 的负号（力指向平衡位置）；看见速度最大在平衡位置、加速度最大在两端。",
	"formulas": "F = -k·x；T = 2π√(m/k)；振幅不影响周期",
	"tune": "k：100→50（变软）→ T 从 0.63s 变 0.89s\nm：1→4 → T 从 0.63s 变 1.26s\n重力开：方块静止时比绿线低 mg/k = 9.8px（手算 1×9.8/100=0.098m，严丝合缝）\n拖更深/更浅释放：T 不变——反直觉结论亲手验证",
	"theory": "k=100,m=1 → T=0.63s；k=50 → 0.89s；m=4 → 1.26s；Ek+Ep 行几乎不动（波动<1%）",
	"think": "L1  弹簧调软，弹簧秤会变迟钝吗？\nL4  引擎有现成的 DampedSpringJoint，为什么我们还要手写 F=-kx？——因为会手写的人，才知道现成的什么时候会骗你。",
	"note": "绿线是平衡位置，x 从它量起（重力开着时它就在原长下方一点）。汽车减震器 = 阻尼振动。",
}

const CARD5 := {
	"title": "示例五 · 迷你太阳系（万有引力）",
	"goal": "理解\"万有引力提供向心力\"；推出 v=√(GM/r) 与 T²∝r³；体会数值模拟的误差从哪来。",
	"formulas": "F = GMm/r²；圆轨道 v = √(GM/r)；T = 2πr/v，即 T² = 4π²·r³/GM",
	"tune": "初速 0.7× → 椭圆轨道，近日点明显变快（开普勒第二定律）\n初速 ≥1.4× → 双曲线逃逸，一去不回（第三宇宙速度的影子）\nGM 倍率调大 → 圆轨道立刻变椭圆（\"太阳变胖了\"）\n跑三组半径记下 T，画 T²–r³ 图：应是一条过原点的直线",
	"theory": "GM=4e7：r=80 → v=707px/s、T=0.71s；r=140 → v=535、T=1.65s；r=200 → v=447、T=2.81s；T²/r³ ≈ 9.9e-7 定值",
	"think": "L3  T²∝r³——你怎么证明不是碰巧？再跑一组半径算比值。\nL4  引擎每秒只算 60 次物理，轨道跑几百圈会漂移吗？",
	"note": "GM 是教学用的\"放大版\"引力常数（4e7 px³/s²），不是真实 G——掌机屏只有 640 宽，半径档也缩到了 80/140/200px。开普勒三定律全在这颗行星里。",
}
