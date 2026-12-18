class_name SettingsScreen
extends UiScreen
## 设置模态屏：按 `SettingsDefs` schema 生成「音频 / 画面 / 体验」三页；键盘与鼠标均可操作。
## 任何改动即时经 `Game.set_setting()` 应用并保存；「体验」页末行为「恢复默认设置」动作。

const ACTION_RESET: StringName = &"action.reset_defaults"
## 文案 key（显示时经 `Loc.t` 取词）。
const TITLE_KEY: StringName = &"settings.title"
const RESET_KEY: StringName = &"settings.reset"
const FOOTER_KEY: StringName = &"settings.footer"
const CREDITS_KEY: StringName = &"settings.credits"
const CHEAT_HINT_KEY: StringName = &"settings.cheat_hint"
const ON_KEY: StringName = &"settings.on"
const OFF_KEY: StringName = &"settings.off"
const SLIDER_HIT_MARGIN := 8.0
const TICK_THROTTLE := 0.08

var _tab: int = 0
var _list: UiList = UiList.new()
var _age: float = 0.0
var _drag_key: StringName = &""
var _last_tick_time: float = -10.0
## 本次运行内是否已通过面板右下角小星星揭示过「作弊模式」行（开启作弊模式本身也会保持揭示）；
## 再次点击小星星会隐藏该行并自动关闭作弊模式。
var _cheat_revealed: bool = false
## 面板左下角「制作团队」文字按钮的悬停态（纯鼠标反馈，键盘不参与）。
var _hover_credits: bool = false


func _init() -> void:
	screen_id = FlowDefs.SCREEN_SETTINGS
	modal = true
	freezes_gameplay = true


func enter(context: UiContext) -> void:
	super.enter(context)
	_tab = 0
	_age = 0.0
	_drag_key = &""
	_last_tick_time = -10.0
	_hover_credits = false
	_rebuild_list()


func update(dt: float) -> void:
	_age += dt


func _section() -> SettingsDefs.Section:
	return SettingsDefs.SECTIONS[_tab]


func _cheat_unlocked() -> bool:
	return _cheat_revealed or (ctx != null and ctx.flow != null and ctx.flow.settings.cheat_mode)


## 小星星是否处于激活态：仅「体验」页激活（呼吸闪动 + 可点击）；其它页签保持静态且不可点击。
func _cheat_egg_active() -> bool:
	return _section() == SettingsDefs.Section.EXPERIENCE


func _row_keys() -> Array[StringName]:
	var out: Array[StringName] = []
	for it: SettingsDefs.Item in SettingsDefs.section_items(_section()):
		if it.key == SettingsDefs.KEY_CHEAT_MODE:
			continue
		out.append(it.key)
	if _section() == SettingsDefs.Section.EXPERIENCE:
		if _cheat_unlocked():
			out.append(SettingsDefs.KEY_CHEAT_MODE)
		out.append(ACTION_RESET)
	return out


## 第 i 行在面板中的视觉槽位：解锁作弊模式后「恢复默认设置」下移一格，空出的槽位留给作弊提示文本。
func _row_slot(i: int) -> int:
	return _row_slot_in(_row_keys(), i)


func _row_slot_in(keys: Array[StringName], i: int) -> int:
	if _section() == SettingsDefs.Section.EXPERIENCE and _cheat_unlocked():
		if i < keys.size() and keys[i] == ACTION_RESET:
			return i + 1
	return i


## 点击面板右下角小星星：未揭示时切到「体验」页、揭示并聚焦「作弊模式」行；
## 已揭示或作弊模式开启时再次点击 → 隐藏该行并自动关闭作弊模式。
func _toggle_cheat() -> void:
	if _cheat_unlocked():
		_hide_cheat()
	else:
		_reveal_cheat()


## 揭示：切到「体验」页、显示并聚焦「作弊模式」行。
func _reveal_cheat() -> void:
	_cheat_revealed = true
	_tab = SettingsDefs.SECTIONS.find(SettingsDefs.Section.EXPERIENCE)
	_rebuild_list()
	var idx: int = _row_keys().find(SettingsDefs.KEY_CHEAT_MODE)
	if idx >= 0:
		_list.select(idx)
	_tick_throttled(1.25, true)


## 隐藏：收起「作弊模式」行，并把作弊模式自动关掉（仅在本次运行内生效，不写入存档）。
func _hide_cheat() -> void:
	_cheat_revealed = false
	if ctx != null and ctx.flow != null and ctx.flow.settings.cheat_mode:
		ctx.game.set_setting(SettingsDefs.KEY_CHEAT_MODE, 0.0)
	_rebuild_list()
	_tick_throttled(0.85, true)


func _rebuild_list() -> void:
	_list.set_count(_row_keys().size())
	_list.index = 0
	_drag_key = &""


func _set_tab(tab: int) -> void:
	var next: int = posmod(tab, SettingsDefs.SECTIONS.size())
	if next == _tab:
		return
	_tab = next
	_rebuild_list()
	ctx.game.ui_sound(&"tick", 0.85, 1.0)


# ============================================================
# 绘制
# ============================================================

func draw(canvas: CanvasItem, context: UiContext) -> void:
	var e: float = clampf(_age / UiDefs.PANEL_FADE_IN, 0.0, 1.0) if UiDefs.PANEL_FADE_IN > 0.0 else 1.0
	e = UiKit.ease_out_cubic(e)
	UiKit.draw_scrim(canvas, FlowDefs.PAUSE_DIM * e)
	var dy: float = -(1.0 - e) * UiDefs.PANEL_FLOAT
	var panel: Rect2 = UiDefs.SETTINGS_PANEL
	UiKit.draw_panel(canvas, context, Rect2(panel.position.x, panel.position.y + dy, panel.size.x, panel.size.y), 0.97 * e)
	UiKit.draw_text(canvas, context, Loc.t(TITLE_KEY), 320.0, UiDefs.SETTINGS_TITLE_Y + dy, UiDefs.SETTINGS_TITLE_SIZE, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": e})
	_draw_tabs(canvas, context, dy, e)
	_draw_rows(canvas, context, dy, e)
	_draw_credits_button(canvas, context, dy, e)
	_draw_cheat_egg(canvas, dy, e)
	UiKit.draw_text(canvas, context, Loc.t(FOOTER_KEY), UiDefs.SETTINGS_FOOTER_RIGHT_X, UiDefs.SETTINGS_FOOTER_Y + dy, UiDefs.SETTINGS_FOOTER_SIZE, Palette.UI_TEXT_DIM,
		{"align": "right", "shadow": false, "alpha": e})


func _draw_tabs(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	for i: int in range(SettingsDefs.SECTIONS.size()):
		var active: bool = i == _tab
		UiKit.draw_tab(canvas, context, Loc.t(SettingsDefs.section_label_key(SettingsDefs.SECTIONS[i])), UiDefs.settings_tab_x(i),
			UiDefs.SETTINGS_TAB_Y + dy, UiDefs.SETTINGS_TAB_SIZE, active,
			Palette.GOLD if active else Color("a89888"), UiDefs.SETTINGS_TAB_UNDERLINE_Y + dy,
			UiDefs.SETTINGS_TAB_UNDERLINE_W, alpha)


func _draw_rows(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	var keys: Array[StringName] = _row_keys()
	var settings: GameSettings = context.settings()
	if settings == null:
		return
	for i: int in range(keys.size()):
		var key: StringName = keys[i]
		var slot: int = _row_slot_in(keys, i)
		var row_y: float = UiDefs.settings_row_y(slot) + dy
		var center_y: float = row_y + UiDefs.SETTINGS_SLIDER_CENTER_OFFSET_Y
		var focused: bool = _list.index == i
		if focused:
			var rect: Rect2 = UiDefs.settings_row_rect(slot)
			var shifted := Rect2(rect.position.x, rect.position.y + dy, rect.size.x, rect.size.y)
			UiKit.draw_focus(canvas, shifted, alpha)
			UiKit.draw_focus_triangle(canvas, shifted.position.x + 7.0, shifted.position.y + shifted.size.y * 0.5, alpha)
		if key == ACTION_RESET:
			UiKit.draw_text(canvas, context, Loc.t(RESET_KEY), UiDefs.SETTINGS_LABEL_X, row_y, UiDefs.SETTINGS_ROW_FONT,
				Palette.GOLD if focused else Palette.UI_TEXT_BODY, {"alpha": alpha, "shadow": focused})
			continue
		var item: SettingsDefs.Item = SettingsDefs.item(key)
		if item == null:
			continue
		UiKit.draw_text(canvas, context, Loc.t(item.label_key), UiDefs.SETTINGS_LABEL_X, row_y, UiDefs.SETTINGS_ROW_FONT,
			Palette.GOLD if focused else Palette.UI_TEXT_BODY, {"alpha": alpha, "shadow": focused})
		var value: float = settings.get_value(key)
		if item.kind == SettingsDefs.Kind.SLIDER:
			var span: float = item.max_value - item.min_value
			var frac: float = (value - item.min_value) / span if span > 0.0 else 0.0
			UiKit.draw_slider(canvas, UiDefs.SETTINGS_SLIDER_X, center_y, frac, focused, alpha)
			UiKit.draw_text(canvas, context, "%d%s" % [roundi(value), item.unit], UiDefs.SETTINGS_VALUE_X, row_y,
				UiDefs.SETTINGS_ROW_FONT, Palette.UI_TEXT_BODY, {"align": "right", "alpha": alpha})
		elif item.kind == SettingsDefs.Kind.CHOICE:
			UiKit.draw_text(canvas, context, _choice_text(key, roundi(value)), UiDefs.SETTINGS_CHOICE_TEXT_X, row_y,
				UiDefs.SETTINGS_ROW_FONT, Palette.GOLD_BRIGHT if focused else Palette.UI_TEXT_BODY, {"align": "center", "alpha": alpha})
		else:
			var on: bool = value >= 0.5
			UiKit.draw_toggle(canvas, UiDefs.SETTINGS_TOGGLE_CENTER_X, center_y, on, alpha)
			UiKit.draw_text(canvas, context, Loc.t(ON_KEY if on else OFF_KEY), UiDefs.SETTINGS_TOGGLE_TEXT_X, row_y, 12.0,
				Palette.GOLD_BRIGHT if on else Palette.UI_TEXT_DIM, {"alpha": alpha})
		if key == SettingsDefs.KEY_CHEAT_MODE and value >= 0.5:
			UiKit.draw_text(canvas, context, Loc.t(CHEAT_HINT_KEY), UiDefs.SETTINGS_LABEL_X + UiDefs.SETTINGS_CHEAT_HINT_INDENT,
				row_y + UiDefs.SETTINGS_CHEAT_HINT_OFFSET_Y, UiDefs.SETTINGS_CHEAT_HINT_SIZE, UiDefs.SETTINGS_CHEAT_HINT_COLOR,
				{"alpha": alpha, "shadow": false})


## 选择型设置项的显示文本：`◀ 选项 ▶`（两侧箭头提示可用左右键 / 点击切换）。
func _choice_text(key: StringName, index: int) -> String:
	var labels: Array[StringName] = SettingsDefs.choice_label_keys(key)
	if labels.is_empty():
		return ""
	return "◀ %s ▶" % Loc.t(labels[clampi(index, 0, labels.size() - 1)])


## 面板左下角「致谢」文字按钮：常态暗金、悬停 `GOLD_BRIGHT` + 同宽下划线，点击压入致谢屏。
func _draw_credits_button(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	var label: String = Loc.t(CREDITS_KEY)
	var y: float = UiDefs.SETTINGS_CREDITS_Y + dy
	UiKit.draw_text(canvas, context, label, UiDefs.SETTINGS_CREDITS_X, y, UiDefs.SETTINGS_CREDITS_SIZE,
		Palette.GOLD_BRIGHT if _hover_credits else UiDefs.MENU_FOOTER_COLOR, {"shadow": false, "alpha": alpha})
	if not _hover_credits:
		return
	var w: float = UiKit.text_width(context, label, UiDefs.SETTINGS_CREDITS_SIZE)
	canvas.draw_rect(Rect2(roundf(UiDefs.SETTINGS_CREDITS_X), roundf(y + 2.0), roundf(w), 1.0),
		UiKit.with_alpha(Palette.GOLD_BRIGHT, alpha), true)


## 右下角小星星：低透明度四角星，纯点击入口、没有任何鼠标悬停反馈（彩蛋不该显眼）。
## 仅「体验」页激活并轻微呼吸闪动；已揭示后保持稍亮的中等亮度。其它页签静态、不可点击。
func _draw_cheat_egg(canvas: CanvasItem, dy: float, alpha: float) -> void:
	var base_alpha: float = UiDefs.SETTINGS_CHEAT_EGG_ALPHA
	if _cheat_egg_active():
		if _cheat_unlocked():
			base_alpha = UiDefs.SETTINGS_CHEAT_EGG_ALPHA_ACTIVE
		else:
			base_alpha += sin(_age * TAU * UiDefs.SETTINGS_CHEAT_EGG_PULSE_HZ) * UiDefs.SETTINGS_CHEAT_EGG_PULSE_AMP
	var a: float = clampf(base_alpha, 0.0, 1.0) * alpha
	if a <= 0.0:
		return
	var rect: Rect2 = UiDefs.SETTINGS_CHEAT_HOTSPOT
	var center := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5 + dy)
	var r: float = UiDefs.SETTINGS_CHEAT_EGG_RADIUS
	var w: float = r * 0.34
	var pts := PackedVector2Array([
		Vector2(center.x, center.y - r), Vector2(center.x + w, center.y - w),
		Vector2(center.x + r, center.y), Vector2(center.x + w, center.y + w),
		Vector2(center.x, center.y + r), Vector2(center.x - w, center.y + w),
		Vector2(center.x - r, center.y), Vector2(center.x - w, center.y - w),
	])
	canvas.draw_colored_polygon(pts, UiKit.with_alpha(Palette.GOLD_BRIGHT, a))


# ============================================================
# 操作
# ============================================================

func _tick_throttled(pitch: float, force: bool = false) -> void:
	if ctx == null:
		return
	var now: float = ctx.flow.ui_time
	if not force and now - _last_tick_time < TICK_THROTTLE:
		return
	_last_tick_time = now
	ctx.game.ui_sound(&"tick", 0.85, pitch)


func _apply_value(key: StringName, raw: float) -> void:
	var item: SettingsDefs.Item = SettingsDefs.item(key)
	if item == null:
		return
	var clamped: float = clampf(raw, item.min_value, item.max_value)
	if is_equal_approx(clamped, ctx.flow.settings.get_value(key)):
		return
	ctx.game.set_setting(key, clamped)
	_tick_throttled(1.1 if item.kind == SettingsDefs.Kind.SLIDER else 1.2)


func _adjust(dir: float) -> void:
	var keys: Array[StringName] = _row_keys()
	if _list.index < 0 or _list.index >= keys.size():
		return
	var key: StringName = keys[_list.index]
	if key == ACTION_RESET:
		return
	var item: SettingsDefs.Item = SettingsDefs.item(key)
	if item == null:
		return
	var cur: float = ctx.flow.settings.get_value(key)
	if item.kind == SettingsDefs.Kind.TOGGLE:
		_apply_value(key, 0.0 if cur >= 0.5 else 1.0)
	elif item.kind == SettingsDefs.Kind.CHOICE:
		var count: int = SettingsDefs.choice_label_keys(key).size()
		if count > 0:
			_apply_value(key, float(posmod(roundi(cur) + int(dir), count)))
	else:
		_apply_value(key, cur + dir * item.step)


func _activate() -> void:
	var keys: Array[StringName] = _row_keys()
	if _list.index < 0 or _list.index >= keys.size():
		return
	var key: StringName = keys[_list.index]
	if key == ACTION_RESET:
		ctx.game.reset_settings()
		_tick_throttled(1.2, true)
		return
	var item: SettingsDefs.Item = SettingsDefs.item(key)
	if item == null:
		return
	if item.kind == SettingsDefs.Kind.TOGGLE:
		_apply_value(key, 0.0 if ctx.flow.settings.get_value(key) >= 0.5 else 1.0)
	elif item.kind == SettingsDefs.Kind.CHOICE:
		_adjust(1.0)


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	# 顺序：Shift+Tab 同时带 Shift，须先判「左翻」再判「右翻」
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		ctx.game.close_modal()
		return true
	if event.is_action_pressed(InputDefs.ACTION_UP):
		if _list.move(-1):
			_tick_throttled(1.0, true)
		return true
	if event.is_action_pressed(InputDefs.ACTION_DOWN):
		if _list.move(1):
			_tick_throttled(1.0, true)
		return true
	if event.is_action_pressed(InputDefs.ACTION_LEFT):
		_adjust(-1.0)
		return true
	if event.is_action_pressed(InputDefs.ACTION_RIGHT):
		_adjust(1.0)
		return true
	if event.is_action_pressed(InputDefs.ACTION_ACCEPT):
		_activate()
		return true
	if event.is_action_pressed(InputDefs.ACTION_TAB_PREV):
		_set_tab(_tab - 1)
		return true
	if event.is_action_pressed(InputDefs.ACTION_TAB_NEXT):
		_set_tab(_tab + 1)
		return true
	return false


func _tab_at(pos: Vector2) -> int:
	for i: int in range(SettingsDefs.SECTIONS.size()):
		if UiKit.hit(pos, UiDefs.settings_tab_rect(i)):
			return i
	return -1


func _row_at(pos: Vector2) -> int:
	var keys: Array[StringName] = _row_keys()
	for i: int in range(keys.size()):
		if UiKit.hit(pos, UiDefs.settings_row_rect(_row_slot_in(keys, i))):
			return i
	return -1


func _drag_to(x: float) -> void:
	var item: SettingsDefs.Item = SettingsDefs.item(_drag_key)
	if item == null:
		return
	var frac: float = clampf((x - UiDefs.SETTINGS_SLIDER_X) / UiDefs.SETTINGS_SLIDER_W, 0.0, 1.0)
	var raw: float = item.min_value + frac * (item.max_value - item.min_value)
	if item.step > 0.0:
		raw = item.min_value + roundf((raw - item.min_value) / item.step) * item.step
	_apply_value(_drag_key, raw)


func pointer_move(pos: Vector2) -> void:
	_hover_credits = UiKit.hit(pos, UiDefs.SETTINGS_CREDITS_RECT)
	if _drag_key != &"":
		_drag_to(pos.x)
		return
	var row: int = _row_at(pos)
	if row >= 0:
		_list.select(row)


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null or not InputDefs.is_pointer_button(button):
		return true
	if _cheat_egg_active() and UiKit.hit(pos, UiDefs.SETTINGS_CHEAT_HOTSPOT):
		_toggle_cheat()
		return true
	if UiKit.hit(pos, UiDefs.SETTINGS_CREDITS_RECT):
		ctx.game.open_credits()
		return true
	var tab: int = _tab_at(pos)
	if tab >= 0:
		_set_tab(tab)
		return true
	var row: int = _row_at(pos)
	if row < 0:
		return true
	_list.select(row)
	var keys: Array[StringName] = _row_keys()
	var key: StringName = keys[row]
	if key == ACTION_RESET:
		ctx.game.reset_settings()
		_tick_throttled(1.2, true)
		return true
	var item: SettingsDefs.Item = SettingsDefs.item(key)
	if item == null:
		return true
	if item.kind == SettingsDefs.Kind.TOGGLE:
		_apply_value(key, 0.0 if ctx.flow.settings.get_value(key) >= 0.5 else 1.0)
	elif item.kind == SettingsDefs.Kind.CHOICE:
		_adjust(1.0)
	else:
		var track_left: float = UiDefs.SETTINGS_SLIDER_X - SLIDER_HIT_MARGIN
		var track_right: float = UiDefs.SETTINGS_SLIDER_X + UiDefs.SETTINGS_SLIDER_W + SLIDER_HIT_MARGIN
		if pos.x >= track_left and pos.x <= track_right:
			_drag_key = key
			_drag_to(pos.x)
	return true


func pointer_up(_pos: Vector2) -> void:
	_drag_key = &""
