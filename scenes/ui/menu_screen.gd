class_name MenuScreen
extends UiScreen
## 主界面（实景待机）：只画标题 / 提示 / 页脚，刑场由 `ArenaView` 露出。
## `MENU` 时呼吸提示；进入 `INTRO` 后同一屏把文字淡出并上移 6px，接上走入转场。
## 页脚五项（静音 / 语言 / 记录 / 教程 / 设置）共用同一交互：悬停变亮 + 实测字宽下划线，点击触发对应命令。

const FOOTER_LABEL_KEYS: Dictionary[StringName, StringName] = {
	UiDefs.MENU_FOOTER_MUTE: &"menu.footer_mute",
	UiDefs.MENU_FOOTER_LANGUAGE: &"menu.footer_language",
	UiDefs.MENU_FOOTER_CREDITS: &"menu.footer_credits",
	UiDefs.MENU_FOOTER_RECORDS: &"menu.footer_records",
	UiDefs.MENU_FOOTER_TUTORIAL: &"menu.footer_tutorial",
	UiDefs.MENU_FOOTER_SETTINGS: &"menu.footer_settings",
}
const FOOTER_MUTE_KEY: StringName = &"menu.footer_muted"
const FOOTER_LANGUAGE_KEY: StringName = &"menu.footer_language"
const TITLE_KEY: StringName = &"menu.title"
const SUBTITLE_KEY: StringName = &"menu.subtitle"
const HINT_KEY: StringName = &"menu.hint"

var _age: float = 0.0
## 当前悬停的页脚项 id；空表示无悬停。
var _hover_footer: StringName = &""
var _top_dim: GradientTexture2D = null
var _bottom_dim: GradientTexture2D = null


func _init() -> void:
	screen_id = FlowDefs.SCREEN_MENU
	modal = false
	freezes_gameplay = false


func enter(context: UiContext) -> void:
	super.enter(context)
	_age = 0.0
	_hover_footer = &""
	if _top_dim == null:
		_top_dim = UiKit.vertical_gradient(Color(0.0, 0.0, 0.0, UiDefs.MENU_DIM_ALPHA), Color(0.0, 0.0, 0.0, 0.0))
		_bottom_dim = UiKit.vertical_gradient(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, UiDefs.MENU_DIM_ALPHA))


func update(dt: float) -> void:
	_age += dt


func draw(canvas: CanvasItem, context: UiContext) -> void:
	if context.sim == null:
		return
	match context.sim.state:
		Simulation.State.MENU:
			var dim_in: float = clampf(_age / UiDefs.MENU_DIM_FADE_IN, 0.0, 1.0) if UiDefs.MENU_DIM_FADE_IN > 0.0 else 1.0
			_draw_content(canvas, context, 0.0, dim_in)
		Simulation.State.INTRO:
			# 仅主界面开局走入淡出菜单文字；结算 / 结局重开的走入不显示主界面文字
			if not context.sim.intro_from_menu:
				return
			var p: float = clampf(context.sim.intro_t / FlowDefs.MENU_TEXT_FADE, 0.0, 1.0) if FlowDefs.MENU_TEXT_FADE > 0.0 else 1.0
			_draw_content(canvas, context, p, 1.0)
		_:
			pass


## `fade_p`：0 完整显示 → 1 已淡出；`dim_in`：渐暗层淡入系数。
func _draw_content(canvas: CanvasItem, context: UiContext, fade_p: float, dim_in: float) -> void:
	var alpha: float = 1.0 - fade_p
	if alpha <= 0.0:
		return
	var rise: float = -FlowDefs.MENU_TEXT_RISE * fade_p
	var dim_a: float = dim_in * alpha
	if _top_dim != null:
		canvas.draw_texture_rect(_top_dim, Rect2(0.0, 0.0, GameMath.W, UiDefs.MENU_TOP_DIM_H), false, Color(1.0, 1.0, 1.0, dim_a))
		canvas.draw_texture_rect(_bottom_dim, Rect2(0.0, UiDefs.MENU_BOTTOM_DIM_Y, GameMath.W, UiDefs.MENU_BOTTOM_DIM_H), false, Color(1.0, 1.0, 1.0, dim_a))
	var tx: float = UiDefs.MENU_TITLE_X
	var ty: float = UiDefs.MENU_TITLE_Y + rise
	# 中文主标两字/三字可撑满 58 号；英文名较长，降到 44 号避免顶到两侧
	var title_size: float = UiDefs.MENU_TITLE_SIZE_EN if Loc.current() == LocaleDefs.EN else UiDefs.MENU_TITLE_SIZE
	UiKit.draw_text(canvas, context, Loc.t(TITLE_KEY), tx + UiDefs.MENU_TITLE_SHADOW_OFFSET.x, ty + UiDefs.MENU_TITLE_SHADOW_OFFSET.y,
		title_size, Color("7a1622"), {"align": "center", "shadow": false, "alpha": alpha})
	UiKit.draw_text(canvas, context, Loc.t(TITLE_KEY), tx, ty, title_size, Color("f4ead6"),
		{"align": "center", "stroke": true, "strokeWidth": UiDefs.MENU_TITLE_STROKE, "strokeColor": Color("240a10"), "shadow": false, "alpha": alpha})
	UiKit.draw_text(canvas, context, Loc.t(SUBTITLE_KEY), tx, UiDefs.MENU_SUB_Y + rise, 10.0, Color("d9a94a"),
		{"align": "center", "latin": true, "shadow": false, "alpha": alpha})
	DrawUtils.draw_ui(canvas, context.ui_tex, SpriteDefs.UI_RECTS[&"flourish"],
		tx - UiDefs.MENU_FLOURISH_W * 0.5, UiDefs.MENU_FLOURISH_Y + rise, UiDefs.MENU_FLOURISH_W, UiDefs.MENU_FLOURISH_H, 0.9 * alpha)
	var t: float = context.flow.ui_time
	var blink: float = clampf(UiDefs.MENU_HINT_BLINK_BASE + UiDefs.MENU_HINT_BLINK_AMP * sin(t * UiDefs.MENU_HINT_BLINK_FREQ), 0.25, 1.0)
	UiKit.draw_text(canvas, context, Loc.t(HINT_KEY), tx, UiDefs.MENU_HINT_Y + rise, UiDefs.MENU_HINT_SIZE, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 3.0, "alpha": blink * alpha})
	var muted: bool = context.game.is_muted()
	for id: StringName in UiDefs.MENU_FOOTER_IDS:
		_draw_footer(canvas, context, id, _footer_label(id, muted), rise, alpha)


## 页脚项：默认暗金、悬停 `GOLD_BRIGHT` + 与文字同宽同位的下划线；「制作团队」单独占页脚上方一行。
func _draw_footer(canvas: CanvasItem, context: UiContext, id: StringName, label: String, rise: float, alpha: float) -> void:
	var x: float = UiDefs.menu_footer_x(id)
	var base_y: float = UiDefs.menu_footer_y(id) + rise
	var right: bool = UiDefs.menu_footer_align_right(id)
	var hovered: bool = _hover_footer == id
	var color: Color = Palette.GOLD_BRIGHT if hovered else UiDefs.MENU_FOOTER_COLOR
	UiKit.draw_text(canvas, context, label, x, base_y, UiDefs.MENU_FOOTER_SIZE, color,
		{"align": "right" if right else "left", "shadow": false, "alpha": alpha})
	if not hovered:
		return
	var w: float = UiKit.text_width(context, label, UiDefs.MENU_FOOTER_SIZE)
	var left: float = x - w if right else x
	canvas.draw_rect(Rect2(roundf(left), roundf(base_y + UiDefs.MENU_FOOTER_UNDERLINE_DY), roundf(w), UiDefs.MENU_FOOTER_UNDERLINE_H),
		UiKit.with_alpha(Palette.GOLD_BRIGHT, alpha), true)


func _footer_label(id: StringName, muted: bool) -> String:
	if id == UiDefs.MENU_FOOTER_MUTE and muted:
		return Loc.t(FOOTER_MUTE_KEY)
	if id == UiDefs.MENU_FOOTER_LANGUAGE:
		# 「语言 · 中文 / Lang · English」：模板取当前语言名，点击即在可选语言间循环。
		var idx: int = maxi(LocaleDefs.index_of(Loc.current()), 0)
		return Loc.tf(FOOTER_LANGUAGE_KEY, [Loc.t(LocaleDefs.LABEL_KEYS[idx])])
	return Loc.t(FOOTER_LABEL_KEYS.get(id, &""))


## 页脚项热区：按当前实际文案实测字宽，与文字 / 下划线同一几何。
func _footer_rect(id: StringName) -> Rect2:
	if ctx == null:
		return Rect2()
	var label: String = _footer_label(id, ctx.game.is_muted())
	var w: float = UiKit.text_width(ctx, label, UiDefs.MENU_FOOTER_SIZE)
	return UiDefs.menu_footer_rect(UiDefs.menu_footer_x(id), w, UiDefs.menu_footer_align_right(id), 0.0, UiDefs.menu_footer_y(id))


func _footer_at(pos: Vector2) -> StringName:
	for id: StringName in UiDefs.MENU_FOOTER_IDS:
		if UiKit.hit(pos, _footer_rect(id)):
			return id
	return &""


## 页脚项点击 / 快捷键共用的命令入口。
func _activate_footer(id: StringName) -> void:
	match id:
		UiDefs.MENU_FOOTER_MUTE:
			ctx.game.toggle_mute()
		UiDefs.MENU_FOOTER_LANGUAGE:
			ctx.game.toggle_language()
		UiDefs.MENU_FOOTER_CREDITS:
			ctx.game.open_credits()
		UiDefs.MENU_FOOTER_RECORDS:
			ctx.game.open_records()
		UiDefs.MENU_FOOTER_TUTORIAL:
			ctx.game.open_tutorial()
		UiDefs.MENU_FOOTER_SETTINGS:
			ctx.game.open_settings()


func pointer_move(pos: Vector2) -> void:
	if ctx == null or ctx.sim.state != Simulation.State.MENU:
		_hover_footer = &""
		return
	_hover_footer = _footer_at(pos)


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null or ctx.sim.state != Simulation.State.MENU:
		return false
	if InputDefs.is_pointer_button(button):
		var hit_id: StringName = _footer_at(pos)
		if hit_id != &"":
			_activate_footer(hit_id)
			return true
	# 任意鼠标键 / 触摸：开始游戏（不命中页脚快捷项即可）；开始成功时返回 false，
	# 主场景在同一次按下里直接起笔——左键按下即可拖出刀光并结算斩击，走入期间同样生效。
	var started: bool = ctx.game.begin_from_menu()
	return not started


func handle_key(event: InputEventKey) -> bool:
	if ctx == null or ctx.sim.state != Simulation.State.MENU:
		return false
	if not event.pressed or event.echo:
		return false
	# 静音 / 全屏 / 设置（Esc）已由 UiRoot 按动作先处理；H 记录 / T 教程打开界面而不开始游戏；纯修饰键不触发开始
	if event.is_action_pressed(InputDefs.ACTION_RECORDS):
		_activate_footer(UiDefs.MENU_FOOTER_RECORDS)
		return true
	if event.is_action_pressed(InputDefs.ACTION_TUTORIAL):
		_activate_footer(UiDefs.MENU_FOOTER_TUTORIAL)
		return true
	if InputDefs.is_modifier_key(event.keycode) or InputDefs.is_modifier_key(event.physical_keycode):
		return false
	ctx.game.begin_from_menu()
	return true
