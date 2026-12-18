class_name RecordsScreen
extends UiScreen
## 处刑记录模态屏：按当前排序展示历史成绩（7 行窗口）；弑君行以金色「弑君」、金色分数与左侧金条标注。
## `Q / E` 或点击页签切排序（持久化到存档并记住），`↑↓ / W S` 移动光标并滚动窗口，`Esc` 关闭回到来源层；只读。

const FOOTER_KEY: StringName = &"records.footer"
const EMPTY_TITLE_KEY: StringName = &"records.empty_title"
const EMPTY_HINT_KEY: StringName = &"records.empty_hint"
const TITLE_KEY: StringName = &"records.title"
const SUMMARY_KEY: StringName = &"records.summary"
const ROW_STATS_KEY: StringName = &"records.row_stats"
## 行内列位置（基线：12 号小字行顶 + 16；分数 16 号基线 + 17）。
const COL_INDEX_X := 88.0
const COL_BADGE_X := 122.0
const COL_SCORE_X := 196.0
const COL_DETAIL_X := 268.0
const COL_DATE_RIGHT_X := 558.0
const FOOTER_COUNT_RIGHT_X := 556.0
const SMALL_BASELINE_OFFSET := 16.0
const SCORE_BASELINE_OFFSET := 17.0
const REGICIDE_BAR_X := 78.0
const REGICIDE_BAR_OFFSET_Y := 4.0
const REGICIDE_BAR_W := 2.0
const REGICIDE_BAR_H := 16.0
const COLOR_BADGE_HANGING := Color("a86058")
const COLOR_SCORE_HANGING := Color("e8d8c8")
const COLOR_DETAIL := Color("b8a890")
const COLOR_SUMMARY := Color("b8a890")
const COLOR_TAB_IDLE := Color("a89888")

var _age: float = 0.0
var _index: int = 0
var _scroll_top: int = 0
var _hover_tab: int = -1
var _hover_row: int = -1


func _init() -> void:
	screen_id = FlowDefs.SCREEN_RECORDS
	modal = true
	freezes_gameplay = true


func enter(context: UiContext) -> void:
	super.enter(context)
	_age = 0.0
	_index = 0
	_scroll_top = 0
	_hover_tab = -1
	_hover_row = -1


func update(dt: float) -> void:
	_age += dt


## 当前排序键（读存档偏好）。
func current_sort() -> StringName:
	var profile: ProfileData = _profile()
	if profile == null:
		return ProfileDefs.DEFAULT_SORT
	return profile.sort_mode


## 当前选中行（排序后列表下标）。
func current_index() -> int:
	return _index


## 窗口顶部对应的记录下标。
func scroll_top() -> int:
	return _scroll_top


func _profile() -> ProfileData:
	if ctx == null or ctx.game == null:
		return null
	return ctx.game.profile


func _records_count() -> int:
	var profile: ProfileData = _profile()
	if profile == null:
		return 0
	return profile.total_runs()


# ============================================================
# 绘制
# ============================================================

func draw(canvas: CanvasItem, context: UiContext) -> void:
	var e: float = clampf(_age / UiDefs.PANEL_FADE_IN, 0.0, 1.0) if UiDefs.PANEL_FADE_IN > 0.0 else 1.0
	e = UiKit.ease_out_cubic(e)
	UiKit.draw_scrim(canvas, FlowDefs.PAUSE_DIM * e)
	var dy: float = -(1.0 - e) * UiDefs.PANEL_FLOAT
	var panel: Rect2 = UiDefs.RECORDS_PANEL
	UiKit.draw_panel(canvas, context, Rect2(panel.position.x, panel.position.y + dy, panel.size.x, panel.size.y), 0.97 * e)
	UiKit.draw_text(canvas, context, Loc.t(TITLE_KEY), 320.0, UiDefs.RECORDS_TITLE_Y + dy, UiDefs.RECORDS_TITLE_SIZE, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": e})
	_draw_tabs(canvas, context, dy, e)
	var profile: ProfileData = _profile()
	if profile == null:
		return
	var records: Array[RunRecord] = profile.sorted_records(profile.sort_mode)
	var best_text: String = str(profile.best_score()).lpad(6, "0") if profile.total_runs() > 0 else "—"
	var summary: String = Loc.tf(SUMMARY_KEY, [best_text, profile.total_runs()])
	UiKit.draw_text(canvas, context, summary, 320.0, UiDefs.RECORDS_SUMMARY_Y + dy, UiDefs.RECORDS_SUMMARY_SIZE, COLOR_SUMMARY,
		{"align": "center", "shadow": false, "alpha": e})
	_draw_rows(canvas, context, records, dy, e)
	_draw_footer(canvas, context, records.size(), dy, e)


func _draw_tabs(canvas: CanvasItem, context: UiContext, dy: float, alpha: float) -> void:
	var mode: StringName = current_sort()
	for i: int in range(ProfileDefs.SORTS.size()):
		var active: bool = mode == ProfileDefs.SORTS[i]
		var color: Color = Palette.GOLD if active else (Palette.GOLD_BRIGHT if _hover_tab == i else COLOR_TAB_IDLE)
		UiKit.draw_tab(canvas, context, Loc.t(ProfileDefs.sort_label_key(ProfileDefs.SORTS[i])), UiDefs.record_tab_x(i),
			UiDefs.RECORDS_TAB_Y + dy, UiDefs.RECORDS_TAB_SIZE, active, color,
			UiDefs.RECORDS_TAB_UNDERLINE_Y + dy, UiDefs.RECORDS_TAB_UNDERLINE_W, alpha, Palette.GOLD_BRIGHT)


func _draw_rows(canvas: CanvasItem, context: UiContext, records: Array[RunRecord], dy: float, alpha: float) -> void:
	if records.is_empty():
		UiKit.draw_text(canvas, context, Loc.t(EMPTY_TITLE_KEY), 320.0, UiDefs.RECORDS_LIST_Y + 64.0 + dy, 16.0, Palette.UI_TEXT_BODY,
			{"align": "center", "shadow": false, "alpha": alpha})
		UiKit.draw_text(canvas, context, Loc.t(EMPTY_HINT_KEY), 320.0, UiDefs.RECORDS_LIST_Y + 92.0 + dy, 12.0, Palette.UI_TEXT_DIM,
			{"align": "center", "shadow": false, "alpha": alpha})
		return
	var visible_count: int = mini(UiDefs.RECORDS_VISIBLE_ROWS, records.size() - _scroll_top)
	for slot: int in range(visible_count):
		var idx: int = _scroll_top + slot
		var rec: RunRecord = records[idx]
		var rect: Rect2 = UiDefs.record_row_rect(slot)
		var top: float = rect.position.y + dy
		if idx == _index:
			UiKit.draw_focus(canvas, Rect2(rect.position.x, top, rect.size.x, rect.size.y), alpha)
		if rec.is_regicide():
			canvas.draw_rect(Rect2(REGICIDE_BAR_X, top + REGICIDE_BAR_OFFSET_Y, REGICIDE_BAR_W, REGICIDE_BAR_H),
				UiKit.with_alpha(Palette.GOLD_BRIGHT, 0.9 * alpha), true)
		var small_y: float = top + SMALL_BASELINE_OFFSET
		UiKit.draw_text(canvas, context, "#%d" % (idx + 1), COL_INDEX_X, small_y, 12.0, Palette.UI_TEXT_DIM,
			{"shadow": false, "alpha": alpha})
		var badge_col: Color = Palette.GOLD_BRIGHT if rec.is_regicide() else COLOR_BADGE_HANGING
		UiKit.draw_text(canvas, context, Loc.t(ProfileDefs.outcome_label_key(rec.outcome)), COL_BADGE_X, small_y, 12.0,
			badge_col, {"shadow": false, "alpha": alpha})
		var score_col: Color = Palette.GOLD_BRIGHT if rec.is_regicide() else COLOR_SCORE_HANGING
		UiKit.draw_text(canvas, context, str(rec.score).lpad(6, "0"), COL_SCORE_X, top + SCORE_BASELINE_OFFSET, 16.0, score_col,
			{"alpha": alpha})
		UiKit.draw_text(canvas, context, Loc.tf(ROW_STATS_KEY, [DrawUtils.fmt_time(rec.elapsed), rec.max_combo, rec.kills]),
			COL_DETAIL_X, small_y, 12.0, COLOR_DETAIL, {"shadow": false, "alpha": alpha})
		UiKit.draw_text(canvas, context, rec.short_date(), COL_DATE_RIGHT_X, small_y, 12.0, Palette.UI_TEXT_DIM,
			{"align": "right", "shadow": false, "alpha": alpha})


func _draw_footer(canvas: CanvasItem, context: UiContext, total: int, dy: float, alpha: float) -> void:
	UiKit.draw_text(canvas, context, Loc.t(FOOTER_KEY), 320.0, UiDefs.RECORDS_FOOTER_Y + dy, UiDefs.RECORDS_FOOTER_SIZE, Palette.UI_TEXT_DIM,
		{"align": "center", "shadow": false, "alpha": alpha})
	var count_text: String = "0 / 0"
	if total > 0:
		count_text = "%d-%d / %d" % [_scroll_top + 1, mini(_scroll_top + UiDefs.RECORDS_VISIBLE_ROWS, total), total]
	UiKit.draw_text(canvas, context, count_text, FOOTER_COUNT_RIGHT_X, UiDefs.RECORDS_FOOTER_Y + dy, 12.0, Palette.UI_TEXT_DIM,
		{"align": "right", "shadow": false, "alpha": alpha})


# ============================================================
# 操作
# ============================================================

func _set_sort(mode: StringName) -> void:
	if ctx == null or not ProfileDefs.is_valid_sort(mode):
		return
	var profile: ProfileData = _profile()
	if profile == null or profile.sort_mode == mode:
		return
	ctx.game.set_record_sort(mode)
	_index = 0
	_scroll_top = 0


func _keep_in_view(count: int) -> void:
	if _index < _scroll_top:
		_scroll_top = _index
	elif _index >= _scroll_top + UiDefs.RECORDS_VISIBLE_ROWS:
		_scroll_top = _index - UiDefs.RECORDS_VISIBLE_ROWS + 1
	_scroll_top = clampi(_scroll_top, 0, maxi(0, count - UiDefs.RECORDS_VISIBLE_ROWS))


func _move(delta: int) -> void:
	var count: int = _records_count()
	if count <= 0:
		return
	var next: int = clampi(_index + delta, 0, count - 1)
	if next == _index:
		return
	_index = next
	_keep_in_view(count)
	ctx.game.ui_sound(&"tick", 0.85, 1.0)


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		ctx.game.close_modal()
		return true
	if event.is_action_pressed(InputDefs.ACTION_TAB_PREV):
		if current_sort() == ProfileDefs.SORT_TIME:
			_set_sort(ProfileDefs.SORT_SCORE)
		return true
	if event.is_action_pressed(InputDefs.ACTION_TAB_NEXT):
		if current_sort() == ProfileDefs.SORT_SCORE:
			_set_sort(ProfileDefs.SORT_TIME)
		return true
	if event.is_action_pressed(InputDefs.ACTION_UP):
		_move(-1)
		return true
	if event.is_action_pressed(InputDefs.ACTION_DOWN):
		_move(1)
		return true
	return false


## 命中列表区第 `slot` 个可视行返回槽位，否则 -1。
func _row_slot_at(pos: Vector2) -> int:
	if pos.x < UiDefs.RECORDS_LIST_X or pos.x > UiDefs.RECORDS_LIST_X + UiDefs.RECORDS_LIST_W:
		return -1
	var rel: float = pos.y - UiDefs.RECORDS_LIST_Y
	if rel < 0.0:
		return -1
	var slot: int = int(floorf(rel / UiDefs.RECORDS_ROW_H))
	if slot < 0 or slot >= UiDefs.RECORDS_VISIBLE_ROWS:
		return -1
	return slot


func pointer_move(pos: Vector2) -> void:
	_hover_tab = -1
	for i: int in range(ProfileDefs.SORTS.size()):
		if UiKit.hit(pos, UiDefs.record_tab_rect(i)):
			_hover_tab = i
			break
	_hover_row = -1
	var count: int = _records_count()
	var slot: int = _row_slot_at(pos)
	if slot >= 0 and _scroll_top + slot < count:
		_hover_row = slot
		_index = _scroll_top + slot


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null:
		return true
	if not InputDefs.is_pointer_button(button):
		return true
	for i: int in range(ProfileDefs.SORTS.size()):
		if UiKit.hit(pos, UiDefs.record_tab_rect(i)):
			_set_sort(ProfileDefs.SORTS[i])
			return true
	var count: int = _records_count()
	var slot: int = _row_slot_at(pos)
	if slot >= 0 and _scroll_top + slot < count:
		_index = _scroll_top + slot
	return true
