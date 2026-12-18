class_name FlowDefs
extends RefCounted
## 游戏流程常量（界面栈、待机刷怪、走入转场、转场遮罩、暂停压暗）：主界面实景化与流程协调的唯一数值源。

# —— 屏幕 ID ——
const SCREEN_MENU: StringName = &"menu"
const SCREEN_PAUSE: StringName = &"pause"
const SCREEN_SETTINGS: StringName = &"settings"
const SCREEN_TUTORIAL: StringName = &"tutorial"
const SCREEN_RECORDS: StringName = &"records"
const SCREEN_CREDITS: StringName = &"credits"
const SCREEN_GAMEOVER: StringName = &"gameover"
const SCREEN_ENDING: StringName = &"ending"
const SCREEN_HANGING: StringName = &"hanging"
const SCREENS: Array[StringName] = [SCREEN_MENU, SCREEN_PAUSE, SCREEN_SETTINGS, SCREEN_TUTORIAL, SCREEN_RECORDS, SCREEN_CREDITS, SCREEN_GAMEOVER, SCREEN_ENDING, SCREEN_HANGING]
## 栈顶为该屏且世界处于 `playing` 时冻结模拟（暂停与从暂停打开的设置 / 教程 / 记录 / 制作团队）。
const SCREEN_FREEZES: Dictionary[StringName, bool] = {
	SCREEN_MENU: false,
	SCREEN_PAUSE: true,
	SCREEN_SETTINGS: true,
	SCREEN_TUTORIAL: true,
	SCREEN_RECORDS: true,
	SCREEN_CREDITS: true,
	SCREEN_GAMEOVER: false,
	SCREEN_ENDING: false,
	SCREEN_HANGING: false,
}

# —— 主界面实景待机（抛犯人，无角色无 HUD 无判罚）——
const ATTRACT_FIRST_DELAY: float = 0.50
const ATTRACT_INTERVAL_MIN: float = 0.90
const ATTRACT_INTERVAL_MAX: float = 1.40
const ATTRACT_ARMOR_CHANCE: float = 0.20
const ATTRACT_MAX_ALIVE: int = 4

# —— 主界面文字退场与走入转场 ——
const MENU_TEXT_FADE: float = 0.65
const MENU_TEXT_RISE: float = 6.0
const INTRO_EXEC_DELAY: float = 0.05
const INTRO_EXEC_TIME: float = 0.78
const INTRO_KING_DELAY: float = 0.12
const INTRO_KING_TIME: float = 0.82
const INTRO_HOLD: float = 0.15
## 走入总时长 = max(0.05 + 0.78, 0.12 + 0.82) + 0.15。
const INTRO_TOTAL: float = 1.09
const INTRO_EXEC_START_X: float = -196.0
const INTRO_EXEC_END_X: float = -25.0
const INTRO_KING_START_X: float = 652.0
const INTRO_KING_END_X: float = 470.0
const INTRO_EXEC_STEP_AMP: float = 4.0
const INTRO_EXEC_STEPS: int = 3
const INTRO_EXEC_STEP_INTERVAL: float = 0.26
const KING_ARRIVE_LAUGH: float = 0.90

# —— HUD 入场与转场 ——
const HUD_REVEAL_TIME: float = 0.22
const HUD_REVEAL_RISE: float = 6.0
const FADE_OUT: float = 0.25
const FADE_IN: float = 0.30

# —— 暂停压暗与 BGM 压低 ——
const PAUSE_DIM: float = 0.55
const PAUSE_BGM_DUCK: float = 0.45

const PENDING_GOTO_MENU: StringName = &"goto_menu"


## 该屏压栈时是否冻结世界（仅当世界处于 `playing` 时生效）。
static func screen_freezes(id: StringName) -> bool:
	return bool(SCREEN_FREEZES.get(id, false))
