class_name FeedbackText
extends RefCounted
## 文字反馈词法（唯一拼接处）：数值词一律「名 ±值」，词条用 ` · ` 连接，倍率一位小数。
## 名词（连击 / 怒气 / HP / MISS / 状态词）定义在 `data/feedback_defs.gd`。

const SEP := " · "


## 得分主字：`+N`（不写「分」）。
static func score(n: int) -> String:
	return "+" + str(n)


## 收益词条：`名 +N`（整数，如「连击 +1」）。
static func gain(label: String, n: int) -> String:
	return "%s +%d" % [label, n]


## 收益词条：`名 +数值`（浮点取 `GameMath.fmt_num`，如「怒气 +10」）。
static func gain_num(label: String, n: float) -> String:
	return "%s +%s" % [label, GameMath.fmt_num(n)]


## 损失词条：`名 -N`（整数，如「HP -1」）。
static func loss(label: String, n: int) -> String:
	return "%s -%d" % [label, n]


## 损失词条：`名 -数值`（浮点取 `GameMath.fmt_num`，如「怒气 -66」）。
static func loss_num(label: String, n: float) -> String:
	return "%s -%s" % [label, GameMath.fmt_num(n)]


## 乘法修正：`名 ×N.N`（一位小数，如「连击 ×1.5」）。
static func mult(label: String, x: float) -> String:
	return "%s ×%.1f" % [label, x]


## 词条连接：忽略空串，用 ` · ` 拼接。
static func join(parts: Array[String]) -> String:
	var out: Array[String] = []
	for p: String in parts:
		if p != "":
			out.append(p)
	return SEP.join(out)
