class_name CreditsScreen
extends UiScreen
## 致谢模态屏：制作人 + 「素材作者」分类作者名单（只读、无分页、无按键焦点）。
## 左列分类标签、右列名单；名单行数读 `CreditsDefs` 的文案 key（`Loc.lines` 拆行），整屏从上往下流式排布。
## 底部页脚「Esc 返回」同时是可点击按钮（与主界面页脚项同类：默认暗金、悬停 `GOLD_BRIGHT` + 同宽下划线）。
## `Esc` / 点击页脚按钮 / 点击面板外暗幕都回上一层：`Game.close_modal()`。

const COLOR_LABEL := Color("a89888")
const COLOR_BODY := Color("e8d8c8")
const COLOR_RULE := Color("6b5636")

var _age: float = 0.0
var _hover_footer: bool = false


func _init() -> void:
	screen_id = FlowDefs.SCREEN_CREDITS
	modal = true
	freezes_gameplay = true


func enter(context: UiContext) -> void:
	super.enter(context)
	_age = 0.0
	_hover_footer = false


func update(dt: float) -> void:
	_age += dt


# ============================================================
# 绘制
# ============================================================

func draw(canvas: CanvasItem, context: UiContext) -> void:
	var e: float = clampf(_age / UiDefs.PANEL_FADE_IN, 0.0, 1.0) if UiDefs.PANEL_FADE_IN > 0.0 else 1.0
	e = UiKit.ease_out_cubic(e)
	UiKit.draw_scrim(canvas, FlowDefs.PAUSE_DIM * e)
	var dy: float = -(1.0 - e) * UiDefs.PANEL_FLOAT
	var panel: Rect2 = UiDefs.CREDITS_PANEL
	UiKit.draw_panel(canvas, context, Rect2(panel.position.x, panel.position.y + dy, panel.size.x, panel.size.y), 0.97 * e)
	UiKit.draw_text(canvas, context, Loc.t(CreditsDefs.TITLE_KEY), 320.0, UiDefs.CREDITS_TITLE_Y + dy,
		UiDefs.CREDITS_TITLE_SIZE, Palette.GOLD, {"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": e})
	var rule_y: float = UiDefs.CREDITS_RULE_Y + dy
	canvas.draw_rect(Rect2(panel.position.x + UiDefs.CREDITS_RULE_INSET, rule_y,
		panel.size.x - UiDefs.CREDITS_RULE_INSET * 2.0, 1.0), UiKit.with_alpha(COLOR_RULE, e), true)
	_draw_body(canvas, context, dy, e)
	_draw_footer(canvas, context, dy, e)


## 底部「Esc 返回」：与主界面页脚项同类（暗金 / 悬停 `GOLD_BRIGHT` + 实测字宽下划线，居中），点击即关闭。
func _draw_footer(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	var label: String = Loc.t(CreditsDefs.FOOTER_KEY)
	var cx: float = UiDefs.CREDITS_PANEL.get_center().x
	var base_y: float = UiDefs.CREDITS_FOOTER_Y + dy
	var color: Color = Palette.GOLD_BRIGHT if _hover_footer else UiDefs.MENU_FOOTER_COLOR
	UiKit.draw_text(canvas, context, label, cx, base_y, UiDefs.CREDITS_FOOTER_SIZE, color,
		{"align": "center", "shadow": false, "alpha": alpha})
	if not _hover_footer:
		return
	var w: float = UiKit.text_width(context, label, UiDefs.CREDITS_FOOTER_SIZE)
	canvas.draw_rect(Rect2(roundf(cx - w * 0.5), roundf(base_y + UiDefs.MENU_FOOTER_UNDERLINE_DY), roundf(w), UiDefs.MENU_FOOTER_UNDERLINE_H),
		UiKit.with_alpha(Palette.GOLD_BRIGHT, alpha), true)


## 页脚按钮热区：按当前文案实测字宽、居中，向左右各扩 `MENU_FOOTER_HIT_PAD_X`。
func _footer_rect() -> Rect2:
	if ctx == null:
		return Rect2()
	var label: String = Loc.t(CreditsDefs.FOOTER_KEY)
	var w: float = UiKit.text_width(ctx, label, UiDefs.CREDITS_FOOTER_SIZE)
	var cx: float = UiDefs.CREDITS_PANEL.get_center().x
	return Rect2(cx - w * 0.5 - UiDefs.MENU_FOOTER_HIT_PAD_X, UiDefs.CREDITS_FOOTER_Y + UiDefs.MENU_FOOTER_HIT_TOP,
		w + UiDefs.MENU_FOOTER_HIT_PAD_X * 2.0, UiDefs.MENU_FOOTER_HIT_H)


## 正文：制作人一行 → 「素材作者」小标题 → 各分类（标签 + 名单，按行数向下流式排布）。
func _draw_body(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	var y: float = UiDefs.CREDITS_FIRST_Y + dy
	UiKit.draw_text(canvas, context, Loc.t(CreditsDefs.PRODUCER_LABEL_KEY), UiDefs.CREDITS_LABEL_X, y,
		UiDefs.CREDITS_LABEL_FONT, COLOR_LABEL, {"shadow": false, "alpha": alpha})
	UiKit.draw_text(canvas, context, Loc.t(CreditsDefs.PRODUCER_NAME_KEY), UiDefs.CREDITS_BODY_X, y,
		UiDefs.CREDITS_ROW_FONT, Palette.GOLD_BRIGHT, {"shadow": false, "alpha": alpha})
	y += UiDefs.CREDITS_THANKS_GAP + UiDefs.CREDITS_LINE_H
	UiKit.draw_text(canvas, context, Loc.t(CreditsDefs.THANKS_LABEL_KEY), UiDefs.CREDITS_LABEL_X, y,
		UiDefs.CREDITS_LABEL_FONT, Palette.GOLD, {"shadow": false, "alpha": alpha})
	y += UiDefs.CREDITS_SECTION_GAP + UiDefs.CREDITS_LINE_H
	for i: int in range(CreditsDefs.count()):
		var entry: CreditsDefs.EntryDef = CreditsDefs.entry(i)
		if entry == null:
			continue
		var lines: PackedStringArray = Loc.lines(entry.body_key)
		UiKit.draw_text(canvas, context, Loc.t(entry.label_key), UiDefs.CREDITS_LABEL_X, y,
			UiDefs.CREDITS_LABEL_FONT, COLOR_LABEL, {"shadow": false, "alpha": alpha})
		for j: int in range(lines.size()):
			UiKit.draw_text(canvas, context, lines[j], UiDefs.CREDITS_BODY_X, y + float(j) * UiDefs.CREDITS_LINE_H,
				UiDefs.CREDITS_ROW_FONT, COLOR_BODY, {"shadow": false, "alpha": alpha})
		y += float(maxi(1, lines.size())) * UiDefs.CREDITS_LINE_H + UiDefs.CREDITS_SECTION_GAP


# ============================================================
# 输入（只读屏：Esc / 取消键关闭，回到来源层）
# ============================================================

func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		ctx.game.close_modal()
		return true
	return false


## 悬停：页脚按钮变亮 + 下划线（与主界面页脚项同一反馈）。
func pointer_move(pos: Vector2) -> void:
	if ctx == null:
		return
	_hover_footer = _footer_rect().has_point(pos)


## 点击面板外（暗幕）或页脚按钮（「Esc 返回」）都等同返回；点面板内其余位置不做动作。
func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null or not InputDefs.is_pointer_button(button):
		return true
	if not UiKit.hit(pos, UiDefs.CREDITS_PANEL) or _footer_rect().has_point(pos):
		ctx.game.close_modal()
	return true