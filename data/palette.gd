class_name Palette
extends RefCounted
## 语义色板：战斗反馈、弹字、目标标记与 HUD 共用的唯一色源。
## 只收有语义的玩法颜色；看台、面板、背景渐变等静态装饰色留在各视图内部。
## 数组型配色用静态函数返回新数组，避免调用方共享可变常量。

# —— 金 / 白 ——
const GOLD := Color("ffe08a")
const GOLD_BRIGHT := Color("ffd36a")
const GOLD_PALE := Color("fff0b0")
const GOLD_WARM := Color("f4d782")
const GOLD_ORANGE := Color("ffb04a")
const GOLD_DUSK := Color("b0a080")
const WHITE := Color("ffffff")
const WARM_WHITE := Color(1.0, 0.96, 0.88)

# —— 血 / 红 ——
const BLOOD_DEEP := Color("e0303a")
const BLOOD_MID := Color("ff4a4a")
const BLOOD_DARK := Color("a01824")
const BLOOD_ROSE := Color("ff7a6a")
const ALERT := Color("ff5a5a")
const PANIC := Color("ff5a4a")
const RAGE_TEXT := Color("ff4a4a")
const MISS_SUB := Color("ffb0a0")
const RAGE_END := Color("d8a8a8")

# —— 钢 / 紫 ——
const STEEL_LIGHT := Color("c9d6e6")
const STEEL_MID := Color("8794a8")
const VIOLET := Color("c05adf")
const VIOLET_DEEP := Color("8a3aa8")

# —— 单位反馈专用 ——
const HIT_WORD_LOW := Color("dfe8f2")
const HIT_WORD_HIGH := Color("ff7a4a")
const SPAWN_NAME := Color("ff8a5a")
## 账本层损失 / 状态色（暖红）；生命回复色（薄荷绿，与扣血红区分）。
const LEDGER_LOSS := Color("ff8a7a")
const HP_GAIN := Color("8ef0a8")
const HP_GAIN_PALE := Color("d6ffe6")
const HP_GAIN_DEEP := Color("58d88c")
const KING_SLAY_SUB := Color("ff6a5a")
const TIER_UP := Color("ffb86a")

# —— 目标标记与 HUD ——
const HALO_NORMAL := Color(1.0, 216.0 / 255.0, 168.0 / 255.0)
const HALO_NOBLE := Color(217.0 / 255.0, 169.0 / 255.0, 74.0 / 255.0)
const HALO_KING_PANIC := Color(1.0, 176.0 / 255.0, 74.0 / 255.0)
const NOBLE_CROWN_BACK := Color("1a0f1c")
const NOBLE_CROWN_RED := Color("c0303a")
const HP_BAR_BACK := Color("0c0a10")
const HP_BAR_EMPTY := Color("3a3a4a")
const HEART_GLOW := Color(1.0, 58.0 / 255.0, 74.0 / 255.0)
const RED_SCREEN := Color(192.0 / 255.0, 24.0 / 255.0, 24.0 / 255.0)
const GOLD_SCREEN := Color(1.0, 0.84, 0.48)

# —— 界面（主界面 / 暂停 / 设置 / 结算）——
const UI_SCRIM := Color(7.0 / 255.0, 5.0 / 255.0, 11.0 / 255.0)
const UI_FOCUS_FILL := Color(1.0, 0.878, 0.541, 0.16)
const UI_FOCUS_TRIANGLE := Color("ffe08a")
const UI_TEXT_BODY := Color("e8d8c8")
const UI_TEXT_DIM := Color("9a8a80")
const UI_BUTTON_IDLE := Color("c8b8a8")
const UI_SLIDER_TRACK := Color("2a1c22")
const UI_SLIDER_FILL := Color("ffd36a")
const UI_TOGGLE_ON := Color("ffd36a")
const UI_TOGGLE_OFF := Color("4a3a3e")
const UI_TOGGLE_KNOB := Color("1a141c")

# —— 特效叠加层 ——
const TORCH_GLOW := Color(1.0, 138.0 / 255.0, 58.0 / 255.0)
const EXEC_RAGE_GLOW := Color(1.0, 42.0 / 255.0, 42.0 / 255.0)
const CUT_GLOW := Color(1.0, 140.0 / 255.0, 70.0 / 255.0)
const CUT_CORE := Color(1.0, 0.98, 0.92)
const FLASH_LINE_GLOW := Color(1.0, 60.0 / 255.0, 60.0 / 255.0)
const TRAIL_OUTER_LOW := Color(210.0 / 255.0, 50.0 / 255.0, 60.0 / 255.0)
const TRAIL_OUTER_HIGH := Color(1.0, 150.0 / 255.0, 60.0 / 255.0)
const TRAIL_CORE_LOW := Color(1.0, 246.0 / 255.0, 232.0 / 255.0)
const TRAIL_CORE_HIGH := Color(1.0, 198.0 / 255.0, 110.0 / 255.0)
const TRAIL_RAGE_OUTER := Color(1.0, 64.0 / 255.0, 40.0 / 255.0)
const TRAIL_RAGE_CORE := Color(1.0, 196.0 / 255.0, 88.0 / 255.0)


# ============================================================
# 粒子配色（击杀 / 受击 / 环境）
# ============================================================

static func blood_colors() -> Array[Color]:
	return [BLOOD_DEEP, BLOOD_MID, BLOOD_DARK, BLOOD_ROSE]


static func blood_armor_colors() -> Array[Color]:
	return [BLOOD_DEEP, BLOOD_MID, BLOOD_DARK]


static func steel_spark_colors() -> Array[Color]:
	return [STEEL_LIGHT, STEEL_MID, WHITE]


static func crit_spark_colors() -> Array[Color]:
	return [WHITE, GOLD, ALERT]


static func armor_hit_sparks() -> Array[Color]:
	return [GOLD, STEEL_LIGHT, WHITE]


static func noble_blood_colors() -> Array[Color]:
	return [VIOLET, GOLD_BRIGHT, VIOLET_DEEP, GOLD_PALE]


static func noble_spark_colors() -> Array[Color]:
	return [GOLD_BRIGHT, GOLD_WARM, WHITE]


static func confetti_colors() -> Array[Color]:
	return [GOLD_BRIGHT, GOLD_PALE, VIOLET, WHITE]


static func king_blood_colors() -> Array[Color]:
	return [GOLD_BRIGHT, GOLD_WARM, BLOOD_DEEP, BLOOD_MID, GOLD_PALE]


static func king_spark_colors() -> Array[Color]:
	return [GOLD_BRIGHT, WHITE, GOLD_WARM]


static func king_block_spark_colors() -> Array[Color]:
	return [GOLD, WHITE, GOLD_BRIGHT, GOLD_ORANGE]


## 国王碎甲火花：金白 + 赤红（比格挡更烈，强调破甲）。
static func king_break_spark_colors() -> Array[Color]:
	return [GOLD_BRIGHT, WHITE, ALERT, GOLD_PALE]


static func king_return_spark_colors() -> Array[Color]:
	return [GOLD, WHITE, GOLD_DUSK]


static func rage_mote_colors() -> Array[Color]:
	return [GOLD_BRIGHT, PANIC, SPAWN_NAME]


## 恶魔骑士击杀火花：金白系（与普通铠甲冷钢火花区分）。
static func champion_spark_colors() -> Array[Color]:
	return [GOLD_BRIGHT, GOLD_PALE, GOLD_ORANGE, WHITE]


## 回血微粒：薄荷绿 / 淡绿 / 白（从恶魔骑士飞向生命区）。
static func heal_mote_colors() -> Array[Color]:
	return [HP_GAIN, HP_GAIN_PALE, HP_GAIN_DEEP, WHITE]
