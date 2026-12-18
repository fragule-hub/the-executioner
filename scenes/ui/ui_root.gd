class_name UiRoot
extends Node2D
## 界面根节点（取代旧 `OverlayView`）：装配 `UiContext` 与各 `UiScreen`，按 `sim.state` + `flow.stack` 调度
## 屏幕的 `enter/exit/update/draw`；绘制转场黑幕；把键鼠 / 触摸输入按「转场 → 模态栈顶 → 基础屏 → 全局热键」路由。

const GameScript := preload("res://game/game.gd")

var _game: GameScript
var _sim: Simulation
var _flow: GameFlow
var _ctx: UiContext
var _screens: Dictionary[StringName, UiScreen] = {}
var _entered: Dictionary[StringName, bool] = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game = get_node("/root/Game") as GameScript
	_sim = _game.sim
	_flow = _game.flow
	_ctx = UiContext.new()
	_ctx.fonts = FontDefs.load_all()
	_ctx.ui_tex = load(SpriteDefs.IMAGE_PATHS[&"ui"]) as Texture2D
	_ctx.crown_tex = load(SpriteDefs.IMAGE_PATHS[SpriteDefs.CROWN_SHEET]) as Texture2D
	_ctx.exec_tex = load(SpriteDefs.IMAGE_PATHS[SpriteDefs.EXEC_SHEET]) as Texture2D
	_ctx.sim = _sim
	_ctx.game = _game
	_ctx.flow = _flow
	_add_screen(MenuScreen.new())
	_add_screen(PauseScreen.new())
	_add_screen(SettingsScreen.new())
	_add_screen(TutorialScreen.new())
	_add_screen(RecordsScreen.new())
	_add_screen(CreditsScreen.new())
	_add_screen(GameoverScreen.new())
	_add_screen(EndingScreen.new())
	_add_screen(HangingScreen.new())


func _add_screen(screen: UiScreen) -> void:
	_screens[screen.screen_id] = screen


## 由 `Main._process` 每帧调用：进入新出现的屏、退出消失的屏、推进界面动画并请求重绘。
func update(dt: float) -> void:
	_sync_screens(dt, true)
	if _sim != null:
		queue_redraw()


## 同步当前应存活的屏（基础屏 + 模态栈）：新屏 `enter`、退出屏 `exit`；`advance` 时推进界面动画。
## 输入路由前也会调用（不推进动画），保证同帧压栈的新屏已装配 `ctx` 可立即响应输入。
func _sync_screens(dt: float, advance: bool) -> void:
	if _sim == null or _flow == null:
		return
	var live: Array[StringName] = []
	var base_id: StringName = _base_screen_id()
	if base_id != &"":
		live.append(base_id)
	for id: StringName in _flow.stack:
		if not live.has(id):
			live.append(id)
	for id: StringName in _entered.keys():
		if not live.has(id):
			var old: UiScreen = _screens.get(id)
			if old != null:
				old.exit()
			_entered.erase(id)
	for id: StringName in live:
		var screen: UiScreen = _screens.get(id)
		if screen == null:
			continue
		if not _entered.has(id):
			screen.enter(_ctx)
			_entered[id] = true
		if advance:
			screen.update(dt)


# ============================================================
# 屏幕调度
# ============================================================

## 基础屏：由世界状态决定（主界面屏同时承担 `MENU` 与 `INTRO` 的文字淡出）。
func _base_screen_id() -> StringName:
	match _sim.state:
		Simulation.State.MENU, Simulation.State.INTRO:
			return FlowDefs.SCREEN_MENU
		Simulation.State.HANGING:
			return FlowDefs.SCREEN_HANGING
		Simulation.State.GAMEOVER:
			return FlowDefs.SCREEN_GAMEOVER
		Simulation.State.ENDING:
			return FlowDefs.SCREEN_ENDING
		_:
			return &""


func _base_screen() -> UiScreen:
	var id: StringName = _base_screen_id()
	if id == &"":
		return null
	return _screens.get(id)


func _draw() -> void:
	if _sim == null or _ctx == null or _flow == null:
		return
	var base: UiScreen = _base_screen()
	if base != null:
		base.draw(self, _ctx)
	for id: StringName in _flow.stack:
		var modal_screen: UiScreen = _screens.get(id)
		if modal_screen != null:
			modal_screen.draw(self, _ctx)
	if _flow.fade > 0.0:
		draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(0.0, 0.0, 0.0, clampf(_flow.fade, 0.0, 1.0)), true)


# ============================================================
# 输入路由
# ============================================================

## 模态栈顶屏；无模态或栈顶 ID 未注册时返回 null。
func _modal_screen() -> UiScreen:
	if _flow == null:
		return null
	var top: StringName = _flow.top_screen()
	if top == &"":
		return null
	return _screens.get(top)


## 世界处于场内状态（`INTRO / PLAYING`）：无模态时指针放行给 `Main` 起笔 / 收笔。
func _in_field() -> bool:
	return _sim.state == Simulation.State.INTRO or _sim.state == Simulation.State.PLAYING


## 键盘：转场屏蔽 → `INTRO` 丢弃 → 全局热键（静音 / 全屏）→ 模态栈顶独占 → 作弊热键（仅对局中且作弊模式开）→ 全局暂停 / 返回 → 基础屏。
func handle_key(event: InputEventKey) -> bool:
	if _flow == null or _sim == null or event == null:
		return false
	if _flow.blocked():
		return true
	_sync_screens(0.0, false)
	if _sim.state == Simulation.State.INTRO:
		return true
	# 全局即时热键：不依赖焦点屏，模态界面打开时也生效
	if event.is_action_pressed(InputDefs.ACTION_TOGGLE_MUTE, false, true):
		_game.toggle_mute()
		return true
	if event.is_action_pressed(InputDefs.ACTION_TOGGLE_FULLSCREEN, false, true):
		_game.toggle_fullscreen()
		return true
	var modal_screen: UiScreen = _modal_screen()
	if modal_screen != null:
		modal_screen.handle_key(event)
		return true
	# 作弊模式（设置隐藏项开启后生效）：仅对局中、无模态时响应 1 / 2
	if _sim.state == Simulation.State.PLAYING and _flow.settings.cheat_mode and _handle_cheat_key(event):
		return true
	# 全局「暂停 / 返回」（Esc）：主界面打开设置，对局中打开暂停
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		if _sim.state == Simulation.State.MENU:
			_game.open_settings()
			return true
		if _sim.state == Simulation.State.PLAYING:
			_game.enter_pause()
			return true
	var base: UiScreen = _base_screen()
	if base != null:
		return base.handle_key(event)
	return false


## 作弊热键：1 一键满怒 / 2 回满生命；返回是否命中（未命中时继续走后续路由）。
func _handle_cheat_key(event: InputEventKey) -> bool:
	if event.is_action_pressed(InputDefs.ACTION_CHEAT_RAGE, false, true):
		_game.cheat_fill_rage()
		return true
	if event.is_action_pressed(InputDefs.ACTION_CHEAT_HEAL, false, true):
		_game.cheat_heal()
		return true
	return false


## 指针按下：返回 true 表示 UI 消费；`PLAYING / INTRO` 且无模态时返回 false，由 `Main` 起笔（左键点主界面开局同一次按下即起笔）。
func handle_pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if _flow == null or _sim == null:
		return false
	if _flow.blocked():
		return true
	_sync_screens(0.0, false)
	var modal_screen: UiScreen = _modal_screen()
	if modal_screen != null:
		modal_screen.pointer_down(pos, button)
		return true
	if _in_field():
		return false
	var base: UiScreen = _base_screen()
	if base != null:
		# 基础屏返回 false 表示未消费本次按下（主界面左键直接开局），放行给 `Main` 起笔
		return base.pointer_down(pos, button)
	return true


## 指针移动：返回 true 表示 UI 正在消费（悬停 / 拖拽）；`PLAYING / INTRO` 无模态时返回 false 供划痕推进。
func handle_pointer_move(pos: Vector2) -> bool:
	if _flow == null or _sim == null:
		return false
	if _flow.blocked():
		return true
	_sync_screens(0.0, false)
	var modal_screen: UiScreen = _modal_screen()
	if modal_screen != null:
		modal_screen.pointer_move(pos)
		return true
	if _in_field():
		return false
	var base: UiScreen = _base_screen()
	if base != null:
		base.pointer_move(pos)
		return true
	return false


## 指针抬起：通知正在交互的屏（结束滑条拖拽）；`PLAYING / INTRO` 无模态时返回 false 供 `Main` 收笔。
func handle_pointer_up(pos: Vector2) -> bool:
	if _flow == null or _sim == null:
		return false
	if _flow.blocked():
		return true
	_sync_screens(0.0, false)
	var modal_screen: UiScreen = _modal_screen()
	if modal_screen != null:
		modal_screen.pointer_up(pos)
		return true
	if _in_field():
		return false
	var base: UiScreen = _base_screen()
	if base != null:
		base.pointer_up(pos)
		return true
	return false


## 窗口失焦：`PLAYING`、无模态且开启「失焦自动暂停」时打开暂停屏。
func on_focus_lost() -> void:
	if _flow == null or _sim == null:
		return
	if _flow.blocked() or _flow.has_modal():
		return
	if _sim.state != Simulation.State.PLAYING:
		return
	if not _flow.settings.auto_pause:
		return
	_game.enter_pause()
