class_name InputDefs
extends RefCounted
## 输入映射表（Godot InputMap）：玩家操作 → 动作名；具体按键绑定定义在 `project.godot` 的 `[input]`
## （可在编辑器「项目设置 → 输入映射」改键），本文件只放代码引用的动作名常量与查询工具。
## 输入事件一律用 `event.is_action_pressed(action)` 判定，不直接比较 `KEY_*` / `MOUSE_BUTTON_*`。

## 主操作（起笔 / 拖动续笔）：鼠标左键。
const ACTION_STROKE: StringName = &"stroke"
## 静音切换：M。
const ACTION_TOGGLE_MUTE: StringName = &"toggle_mute"
## 全屏切换：F11 / Alt+Enter。
const ACTION_TOGGLE_FULLSCREEN: StringName = &"toggle_fullscreen"
## 结算 / 结局重新开始：R。
const ACTION_RESTART: StringName = &"restart"
## 设置页签左翻：Q / Shift+Tab。
const ACTION_TAB_PREV: StringName = &"tab_prev"
## 设置页签右翻：E / Tab。
const ACTION_TAB_NEXT: StringName = &"tab_next"
## 教程：T（主界面打开教程界面）。
const ACTION_TUTORIAL: StringName = &"tutorial"
## 处刑记录：H（主界面打开记录界面）。
const ACTION_RECORDS: StringName = &"records"
## 作弊模式（设置隐藏项开启后、仅对局中生效）：1 一键满怒 / 2 回满生命。
const ACTION_CHEAT_RAGE: StringName = &"cheat_rage"
const ACTION_CHEAT_HEAL: StringName = &"cheat_heal"
## 内置确认：Enter / 小键盘 Enter / 空格（引擎 `ui_accept`）。
const ACTION_ACCEPT: StringName = &"ui_accept"
## 内置返回 / 暂停：Esc（引擎 `ui_cancel`）。
const ACTION_CANCEL: StringName = &"ui_cancel"
## 内置方向导航（项目设置在引擎默认方向键 / 手柄事件上追加 W / S / A / D）。
const ACTION_UP: StringName = &"ui_up"
const ACTION_DOWN: StringName = &"ui_down"
const ACTION_LEFT: StringName = &"ui_left"
const ACTION_RIGHT: StringName = &"ui_right"

## 本作使用 / 扩展的全部动作（`tests/unit/input_map_test.gd` 校验其在工程中存在且有绑定）。
const ALL_ACTIONS: Array[StringName] = [
	ACTION_STROKE,
	ACTION_TOGGLE_MUTE,
	ACTION_TOGGLE_FULLSCREEN,
	ACTION_RESTART,
	ACTION_TAB_PREV,
	ACTION_TAB_NEXT,
	ACTION_TUTORIAL,
	ACTION_RECORDS,
	ACTION_CHEAT_RAGE,
	ACTION_CHEAT_HEAL,
	ACTION_ACCEPT,
	ACTION_CANCEL,
	ACTION_UP,
	ACTION_DOWN,
	ACTION_LEFT,
	ACTION_RIGHT,
]


## 是否纯修饰键（Shift / Ctrl / Alt / Meta 单独按下不算「任意键」）。
static func is_modifier_key(code: int) -> bool:
	return code == KEY_SHIFT or code == KEY_CTRL or code == KEY_ALT or code == KEY_META


## 鼠标按键 `button`（`MOUSE_BUTTON_*`）是否绑定到 `action`（默认主操作 `stroke`）。
static func is_mouse_button_for(button: int, action: StringName = ACTION_STROKE) -> bool:
	if button <= MOUSE_BUTTON_NONE or not InputMap.has_action(action):
		return false
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == button:
			return true
	return false


## 界面主指针按键：主操作动作绑定的鼠标键，或触摸事件借用的左键（`Main` 以左键路由触摸）。
static func is_pointer_button(button: int) -> bool:
	return button == MOUSE_BUTTON_LEFT or is_mouse_button_for(button, ACTION_STROKE)


## 主操作动作当前绑定的鼠标按键位掩码（`MOUSE_BUTTON_MASK_*`），用于鼠标移动事件里判断是否仍按住。
static func stroke_button_mask() -> int:
	if not InputMap.has_action(ACTION_STROKE):
		return MOUSE_BUTTON_MASK_LEFT
	var mask: int = 0
	for ev: InputEvent in InputMap.action_get_events(ACTION_STROKE):
		if ev is InputEventMouseButton:
			var button: int = (ev as InputEventMouseButton).button_index
			# 左 / 右 / 中键 / 滚轮上下对应掩码位 1 / 2 / 4 / 8 / 16
			if button >= MOUSE_BUTTON_LEFT and button <= MOUSE_BUTTON_WHEEL_DOWN:
				mask |= 1 << (button - 1)
	return mask if mask != 0 else MOUSE_BUTTON_MASK_LEFT
