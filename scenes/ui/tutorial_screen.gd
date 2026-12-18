class_name TutorialScreen
extends UiScreen
## 教程模态屏：5 页分页图文卡（左图示 / 右正文），压在 `GameFlow.stack` 上；翻页读 `TutorialDefs`、
## 布局读 `UiDefs`、图示复用现有像素素材自绘，关闭经 `Game.close_modal()`。
## 从主界面打开时实景待机继续运行，从暂停打开时对局保持冻结。

const FOOTER_KEY: StringName = &"tutorial.footer"
const PREV_KEY: StringName = &"tutorial.prev"
const NEXT_KEY: StringName = &"tutorial.next"
## 切页后正文与图示淡入时长（秒）。
const PAGE_FADE_TIME: float = 0.12
## 图示额外加载的角色贴图（`ui` / `exec` 取自 `UiContext`）。
const ART_TEXTURE_KEYS: Array[StringName] = [&"prisoner0", &"noble0", &"armored_knight2_0", &"king"]

var _page: int = 0
var _age: float = 0.0
var _page_age: float = 0.0
var _hover_prev: bool = false
var _hover_next: bool = false
var _tex: Dictionary[StringName, Texture2D] = {}


func _init() -> void:
	screen_id = FlowDefs.SCREEN_TUTORIAL
	modal = true
	freezes_gameplay = true


func enter(context: UiContext) -> void:
	super.enter(context)
	_page = 0
	_age = 0.0
	_page_age = PAGE_FADE_TIME
	_hover_prev = false
	_hover_next = false
	if _tex.is_empty():
		if context.ui_tex != null:
			_tex[&"ui"] = context.ui_tex
		if context.exec_tex != null:
			_tex[&"exec"] = context.exec_tex
		for key: StringName in ART_TEXTURE_KEYS:
			var tex: Texture2D = load(SpriteDefs.IMAGE_PATHS[key]) as Texture2D
			if tex != null:
				_tex[key] = tex


func update(dt: float) -> void:
	_age += dt
	_page_age = minf(_page_age + dt, PAGE_FADE_TIME)


## 当前页索引（0 起）。
func current_page() -> int:
	return _page


## 跳到指定页（截图工具用；越界夹到首 / 末页，不播提示音）。
func show_page(index: int) -> void:
	var clamped: int = clampi(index, 0, TutorialDefs.PAGE_COUNT - 1)
	if clamped == _page:
		return
	_page = clamped
	_page_age = 0.0


# ============================================================
# 绘制
# ============================================================

func draw(canvas: CanvasItem, context: UiContext) -> void:
	var e: float = clampf(_age / UiDefs.PANEL_FADE_IN, 0.0, 1.0) if UiDefs.PANEL_FADE_IN > 0.0 else 1.0
	e = UiKit.ease_out_cubic(e)
	UiKit.draw_scrim(canvas, FlowDefs.PAUSE_DIM * e)
	var dy: float = -(1.0 - e) * UiDefs.PANEL_FLOAT
	var panel: Rect2 = UiDefs.TUTORIAL_PANEL
	UiKit.draw_panel(canvas, context, Rect2(panel.position.x, panel.position.y + dy, panel.size.x, panel.size.y), 0.97 * e)
	var page: TutorialDefs.PageDef = TutorialDefs.page(_page)
	if page == null:
		return
	UiKit.draw_text(canvas, context, Loc.t(page.title_key), 320.0, UiDefs.TUTORIAL_TITLE_Y + dy, UiDefs.TUTORIAL_TITLE_SIZE, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": e})
	UiKit.draw_text(canvas, context, "%d / %d" % [_page + 1, TutorialDefs.PAGE_COUNT], UiDefs.TUTORIAL_PAGE_X,
		UiDefs.TUTORIAL_PAGE_Y + dy, UiDefs.TUTORIAL_PAGE_SIZE, Palette.UI_TEXT_DIM,
		{"align": "right", "shadow": false, "alpha": e})
	var body_a: float = e * clampf(_page_age / PAGE_FADE_TIME, 0.0, 1.0) if PAGE_FADE_TIME > 0.0 else e
	_draw_art(canvas, page.art, dy, body_a)
	_draw_body(canvas, context, page, dy, body_a)
	_draw_nav(canvas, context, dy, e)
	UiKit.draw_text(canvas, context, Loc.t(FOOTER_KEY), 320.0, UiDefs.TUTORIAL_FOOTER_Y + dy, UiDefs.TUTORIAL_FOOTER_SIZE, Palette.UI_TEXT_DIM,
		{"align": "center", "shadow": false, "alpha": e})


func _draw_body(canvas: CanvasItem, context: UiContext, page: TutorialDefs.PageDef, dy: float, alpha: float) -> void:
	var y: float = UiDefs.TUTORIAL_TEXT_Y
	for key: StringName in page.para_keys:
		for line: String in Loc.lines(key):
			UiKit.draw_text(canvas, context, line, UiDefs.TUTORIAL_TEXT_X, y + dy, UiDefs.TUTORIAL_TEXT_SIZE, Palette.UI_TEXT_BODY,
				{"shadow": false, "alpha": alpha})
			y += UiDefs.TUTORIAL_LINE_H
		y += UiDefs.TUTORIAL_PARA_GAP
	if page.closing_key == &"":
		return
	UiKit.draw_text(canvas, context, Loc.t(page.closing_key), UiDefs.TUTORIAL_TEXT_X, y + dy, UiDefs.TUTORIAL_TEXT_SIZE, Palette.GOLD_BRIGHT,
		{"shadow": false, "alpha": alpha})


func _draw_nav(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	_draw_nav_button(canvas, context, UiDefs.TUTORIAL_PREV_RECT, Loc.t(PREV_KEY), _can_prev(), _can_prev() and _hover_prev, dy, alpha)
	_draw_nav_button(canvas, context, UiDefs.TUTORIAL_NEXT_RECT, Loc.t(NEXT_KEY), _can_next(), _can_next() and _hover_next, dy, alpha)


func _draw_nav_button(canvas: CanvasItem, context: UiContext, rect: Rect2, label: String, enabled: bool, hover: bool, dy: float, alpha: float) -> void:
	var shifted := Rect2(rect.position.x, rect.position.y + dy, rect.size.x, rect.size.y)
	if hover:
		UiKit.draw_focus(canvas, shifted, alpha)
	var col: Color
	if not enabled:
		col = Palette.UI_TEXT_DIM
	elif hover:
		col = Palette.GOLD_BRIGHT
	else:
		col = Palette.UI_BUTTON_IDLE
	var a: float = alpha * (0.55 if not enabled else 1.0)
	UiKit.draw_text(canvas, context, label, rect.position.x + rect.size.x * 0.5,
		rect.position.y + UiDefs.TUTORIAL_NAV_TEXT_OFFSET_Y + dy, UiDefs.TUTORIAL_NAV_FONT, col,
		{"align": "center", "shadow": false, "alpha": a})


# ============================================================
# 左侧图示（静态示意，复用现有素材）
# ============================================================

func _draw_art(canvas: CanvasItem, art_id: StringName, dy: float, alpha: float) -> void:
	var art: Rect2 = UiDefs.TUTORIAL_ART_RECT
	var r := Rect2(art.position.x, art.position.y + dy, art.size.x, art.size.y)
	canvas.draw_rect(r, _a(Color("0d0a12"), 0.92 * alpha), true)
	canvas.draw_rect(r, _a(Palette.UI_TEXT_DIM, 0.35 * alpha), false, 1.0)
	match art_id:
		TutorialDefs.ART_FIELD:
			_draw_art_field(canvas, r, alpha)
		TutorialDefs.ART_HONOR:
			_draw_art_honor(canvas, r, alpha)
		TutorialDefs.ART_ARMOR:
			_draw_art_armor(canvas, r, alpha)
		TutorialDefs.ART_NOBLE:
			_draw_art_noble(canvas, r, alpha)
		TutorialDefs.ART_KING:
			_draw_art_king(canvas, r, alpha)
		_:
			pass


## 第 1 页：上——空中犯人与划痕；下——处刑者与看台国王。
func _draw_art_field(canvas: CanvasItem, r: Rect2, alpha: float) -> void:
	var floor_y: float = r.position.y + 132.0
	var split_y: float = r.position.y + 70.0
	canvas.draw_rect(Rect2(r.position.x + 4.0, floor_y, r.size.x - 8.0, 2.0), _a(Palette.UI_TEXT_DIM, 0.35 * alpha), true)
	_art_sprite(canvas, &"king", SpriteDefs.KING_FRAME_IDLE_0, 48, 48, Rect2(r.position.x + 90.0, r.position.y + 86.0, 44.0, 44.0), alpha)
	_art_sprite(canvas, &"exec", 0, SpriteDefs.EXEC_W, SpriteDefs.EXEC_H, Rect2(r.position.x + 2.0, floor_y - 50.0, 92.0, 48.0), alpha)
	var prisoner := Rect2(r.position.x + 56.0, r.position.y + 12.0, 30.0, 45.0)
	_art_sprite(canvas, &"prisoner0", 0, 30, 45, prisoner, alpha)
	var drop_x: float = prisoner.position.x + prisoner.size.x * 0.5
	# 竖向虚线只从分割线垂下，与横线构成 T 型分割
	_art_dash(canvas, Vector2(drop_x, split_y + 3.0), Vector2(drop_x, floor_y - 3.0), _a(Palette.UI_TEXT_DIM, 0.6 * alpha))
	var p1 := Vector2(r.position.x + 40.0, r.position.y + 44.0)
	var p2 := Vector2(r.position.x + 102.0, r.position.y + 16.0)
	canvas.draw_line(p1, p2, _a(Palette.BLOOD_MID, 0.85 * alpha), 6.0)
	canvas.draw_line(p1, p2, _a(Palette.WARM_WHITE, alpha), 2.0)
	_art_divider(canvas, r, split_y, alpha)


## 第 2 页：上——3 颗满心；下——犯人 + 左 / 右 / 下三条出界箭头。
func _draw_art_honor(canvas: CanvasItem, r: Rect2, alpha: float) -> void:
	var split_y: float = r.position.y + 62.0
	var heart_w: float = 39.0
	var heart_h: float = 34.0
	var gap: float = 3.0
	var total_w: float = heart_w * 3.0 + gap * 2.0
	var hx: float = r.position.x + roundf((r.size.x - total_w) * 0.5)
	var hy: float = r.position.y + 10.0
	for i: int in range(3):
		DrawUtils.draw_ui(canvas, _tex.get(&"ui"), SpriteDefs.UI_RECTS[&"heartFull"], hx + float(i) * (heart_w + gap), hy, heart_w, heart_h, alpha)
	var prisoner := Rect2(r.position.x + 56.0, r.position.y + 78.0, 24.0, 36.0)
	_art_sprite(canvas, &"prisoner0", 0, 30, 45, prisoner, alpha)
	var cx: float = prisoner.position.x + prisoner.size.x * 0.5
	var cy: float = prisoner.position.y + prisoner.size.y * 0.5
	var red: Color = _a(Palette.KING_SLAY_SUB, alpha)
	_art_arrow(canvas, Vector2(cx - 14.0, cy), Vector2(r.position.x + 8.0, cy), red)
	_art_arrow(canvas, Vector2(cx + 14.0, cy), Vector2(r.position.x + r.size.x - 8.0, cy), red)
	_art_arrow(canvas, Vector2(cx, prisoner.end.y + 4.0), Vector2(cx, r.position.y + 144.0), red)
	_art_divider(canvas, r, split_y, alpha)


## 第 3 页：上——小号铠甲犯人 + 头顶 2 格耐久条（与对局 `ArenaView._draw_hp_bar` 同比例）；下——满格怒气条「血怒」。
func _draw_art_armor(canvas: CanvasItem, r: Rect2, alpha: float) -> void:
	var split_y: float = r.position.y + 78.0
	# 1:1 像素：铠甲犯人 44×45；耐久条 6×2、格距 2、底框外扩 1px、距精灵框顶 8px（同 UnitDefs.HpBarDef）
	var frame_w: float = 44.0
	var frame_h: float = 45.0
	var frame_x: float = r.position.x + roundf((r.size.x - frame_w) * 0.5)
	var frame_y: float = r.position.y + 20.0
	_art_sprite(canvas, &"armored_knight2_0", 0, 44, 45, Rect2(frame_x, frame_y, frame_w, frame_h), alpha)
	var cell_w: float = 6.0
	var cell_h: float = 2.0
	var gap: float = 2.0
	var total_w: float = cell_w * 2.0 + gap
	var bx: float = r.position.x + roundf((r.size.x - total_w) * 0.5)
	var by: float = frame_y - 8.0
	for i: int in range(2):
		var x: float = bx + float(i) * (cell_w + gap)
		canvas.draw_rect(Rect2(x - 1.0, by - 1.0, cell_w + 2.0, cell_h + 2.0), _a(Palette.HP_BAR_BACK, alpha), true)
		canvas.draw_rect(Rect2(x, by, cell_w, cell_h), _a(Palette.STEEL_LIGHT, alpha), true)
	_art_divider(canvas, r, split_y, alpha)
	_art_rage_bar(canvas, Rect2(r.position.x + 12.0, r.position.y + 96.0, 112.0, 8.0), 1.0, alpha)
	_label(canvas, Loc.t(&"tutorial.art_rage"), Vector2(r.position.x + r.size.x * 0.5, r.position.y + 130.0), Palette.RAGE_TEXT, alpha)


## 第 4 页：贵族 + 头顶金冠标记（与对局同款）+ 金色光环 + 碎心「名誉-1」。
func _draw_art_noble(canvas: CanvasItem, r: Rect2, alpha: float) -> void:
	var center := Vector2(r.position.x + 42.0, r.position.y + 68.0)
	_art_ring(canvas, center, 36.0, _a(Palette.GOLD_BRIGHT, 0.32 * alpha), 2.0)
	_art_ring(canvas, center, 30.0, _a(Palette.GOLD, 0.22 * alpha), 1.0)
	_art_sprite(canvas, &"noble0", 0, 48, 48, Rect2(r.position.x + 7.0, r.position.y + 33.0, 70.0, 70.0), alpha)
	DrawUtils.draw_noble_crown(canvas, r.position.x + 35.0, r.position.y + 16.0, alpha, 1.5)
	canvas.draw_circle(Vector2(r.position.x + 108.0, r.position.y + 63.0), 28.0, _a(Palette.KING_SLAY_SUB, 0.10 * alpha))
	DrawUtils.draw_ui(canvas, _tex.get(&"ui"), SpriteDefs.UI_RECTS[&"heartEmpty"], r.position.x + 82.0, r.position.y + 40.0, 52.0, 46.0, alpha)
	_label(canvas, Loc.t(&"tutorial.art_honor_loss"), Vector2(r.position.x + 108.0, r.position.y + 106.0), Palette.KING_SLAY_SUB, alpha)


## 第 5 页：场中的大号国王 + 金色无敌光环 + 怒气条「怒气-1」。
func _draw_art_king(canvas: CanvasItem, r: Rect2, alpha: float) -> void:
	var center := Vector2(r.position.x + 68.0, r.position.y + 54.0)
	_art_ring(canvas, center, 50.0, _a(Palette.GOLD, 0.30 * alpha), 2.0)
	_art_ring(canvas, center, 44.0, _a(Palette.GOLD_BRIGHT, 0.42 * alpha), 2.0)
	_art_sprite(canvas, &"king", SpriteDefs.KING_FRAME_IDLE_0, 48, 48, Rect2(r.position.x + 20.0, r.position.y + 6.0, 96.0, 96.0), alpha)
	_art_rage_bar(canvas, Rect2(r.position.x + 14.0, r.position.y + 108.0, 108.0, 8.0), 0.62, alpha)
	_label(canvas, Loc.t(&"tutorial.art_rage_loss"), Vector2(r.position.x + 68.0, r.position.y + 132.0), Palette.KING_SLAY_SUB, alpha)


func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * clampf(alpha, 0.0, 1.0))


func _label(canvas: CanvasItem, text: String, anchor: Vector2, color: Color, alpha: float) -> void:
	UiKit.draw_text(canvas, ctx, text, anchor.x, anchor.y, UiDefs.TUTORIAL_PAGE_SIZE, color,
		{"align": "center", "shadow": false, "alpha": alpha})


func _art_sprite(canvas: CanvasItem, key: StringName, frame: int, fw: int, fh: int, dest: Rect2, alpha: float) -> void:
	var tex: Texture2D = _tex.get(key)
	if tex == null:
		return
	canvas.draw_texture_rect_region(tex, dest, Rect2(float(frame * fw), 0.0, float(fw), float(fh)), Color(1.0, 1.0, 1.0, alpha))


func _art_rage_bar(canvas: CanvasItem, rect: Rect2, frac: float, alpha: float) -> void:
	canvas.draw_rect(Rect2(rect.position.x - 1.0, rect.position.y - 1.0, rect.size.x + 2.0, rect.size.y + 2.0), _a(Palette.GOLD_BRIGHT, alpha), true)
	canvas.draw_rect(rect, _a(Color("2a1016"), alpha), true)
	var fill_w: float = roundf(rect.size.x * clampf(frac, 0.0, 1.0))
	if fill_w > 0.0:
		canvas.draw_rect(Rect2(rect.position.x, rect.position.y, fill_w, rect.size.y), _a(Palette.RAGE_TEXT, alpha), true)


func _art_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	canvas.draw_arc(center, radius, 0.0, TAU, 32, color, width, false)


func _art_arrow(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var dir: Vector2 = (to - from).normalized()
	if dir == Vector2.ZERO:
		return
	var normal := Vector2(-dir.y, dir.x)
	var head_len: float = 7.0
	var head_w: float = 5.0
	var base: Vector2 = to - dir * head_len
	canvas.draw_line(from, base, color, 3.0)
	canvas.draw_colored_polygon(PackedVector2Array([to, base + normal * head_w, base - normal * head_w]), color)


## 图示上下分区的横向虚线（`y` 为绝对 y）。
func _art_divider(canvas: CanvasItem, r: Rect2, y: float, alpha: float) -> void:
	_art_dash(canvas, Vector2(r.position.x + 8.0, y), Vector2(r.position.x + r.size.x - 8.0, y), _a(Palette.UI_TEXT_DIM, 0.45 * alpha))


func _art_dash(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var total: float = from.distance_to(to)
	if total <= 0.0:
		return
	var dir: Vector2 = (to - from) / total
	var dash: float = 5.0
	var gap: float = 4.0
	var pos: float = 0.0
	while pos < total:
		var end_pos: float = minf(pos + dash, total)
		canvas.draw_line(from + dir * pos, from + dir * end_pos, color, 2.0)
		pos += dash + gap


# ============================================================
# 操作
# ============================================================

func _can_prev() -> bool:
	return _page > 0


func _can_next() -> bool:
	return _page < TutorialDefs.PAGE_COUNT - 1


func _step(delta: int) -> bool:
	var target: int = _page + delta
	if target < 0 or target >= TutorialDefs.PAGE_COUNT:
		return false
	_page = target
	_page_age = 0.0
	ctx.game.ui_sound(&"tick", 0.85, 1.0)
	return true


func _close() -> void:
	ctx.game.close_modal()


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		_close()
		return true
	if event.is_action_pressed(InputDefs.ACTION_ACCEPT):
		if not _step(1):
			_close()
		return true
	if event.is_action_pressed(InputDefs.ACTION_LEFT):
		_step(-1)
		return true
	if event.is_action_pressed(InputDefs.ACTION_RIGHT):
		_step(1)
		return true
	return false


func pointer_move(pos: Vector2) -> void:
	_hover_prev = _can_prev() and UiKit.hit(pos, UiDefs.TUTORIAL_PREV_RECT)
	_hover_next = _can_next() and UiKit.hit(pos, UiDefs.TUTORIAL_NEXT_RECT)


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null:
		return true
	if not InputDefs.is_pointer_button(button):
		return true
	if UiKit.hit(pos, UiDefs.TUTORIAL_PREV_RECT):
		_step(-1)
	elif UiKit.hit(pos, UiDefs.TUTORIAL_NEXT_RECT):
		_step(1)
	return true
