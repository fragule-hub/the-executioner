class_name UiDefs
extends RefCounted
## 界面布局与尺寸常量（640×360 逻辑分辨率）：主界面 / 暂停 / 设置 / 教程 / 结算与结局按钮。
## 各屏脚本只读这里的矩形与字号，不重复写位置字面量。

# —— 通用面板动效 ——
const PANEL_FADE_IN: float = 0.15
const PANEL_FLOAT: float = 4.0

# —— 主界面 ——
const MENU_TOP_DIM_H: float = 150.0
const MENU_BOTTOM_DIM_Y: float = 270.0
const MENU_BOTTOM_DIM_H: float = 90.0
const MENU_DIM_ALPHA: float = 0.55
const MENU_DIM_FADE_IN: float = 0.40
const MENU_TITLE_X: float = 320.0
const MENU_TITLE_Y: float = 84.0
const MENU_TITLE_SIZE: float = 58.0
## 英文主标字号：英文名较长，用 44（标题字 ×2 档）居中后宽约 360px，两侧仍留足暗角。
const MENU_TITLE_SIZE_EN: float = 44.0
const MENU_TITLE_SHADOW_OFFSET := Vector2(4.0, 4.0)
const MENU_TITLE_STROKE: float = 7.0
const MENU_SUB_Y: float = 106.0
const MENU_FLOURISH_Y: float = 111.0
const MENU_FLOURISH_W: float = 38.0
const MENU_FLOURISH_H: float = 21.0
const MENU_HINT_Y: float = 322.0
const MENU_HINT_SIZE: float = 15.0
const MENU_HINT_BLINK_BASE: float = 0.55
const MENU_HINT_BLINK_AMP: float = 0.45
const MENU_HINT_BLINK_FREQ: float = 4.2
# —— 主界面页脚快捷项（静音 / 语言 / 制作团队 / 记录 / 教程 / 设置统一交互：悬停变亮 + 实测字宽下划线，点击触发）——
const MENU_FOOTER_Y: float = 346.0
const MENU_FOOTER_SIZE: float = 11.0
const MENU_FOOTER_COLOR := Color("d9a94a")
## 下划线相对基线的纵向偏移与厚度。
const MENU_FOOTER_UNDERLINE_DY: float = 3.0
const MENU_FOOTER_UNDERLINE_H: float = 1.0
## 热区：字宽向左右各扩 `PAD_X`，纵向自基线向上 `HIT_TOP`、高 `HIT_H`。
const MENU_FOOTER_HIT_PAD_X: float = 6.0
const MENU_FOOTER_HIT_TOP: float = -14.0
const MENU_FOOTER_HIT_H: float = 20.0
const MENU_LEFT_FOOTER_X: float = 20.0
## 左下第二项（语言）：紧接「M 音效」右侧，左对齐。
const MENU_LANGUAGE_X: float = 104.0
const MENU_RECORDS_X: float = 460.0
const MENU_TUTORIAL_X: float = 540.0
const MENU_RIGHT_FOOTER_X: float = 620.0
const MENU_FOOTER_MUTE: StringName = &"mute"
const MENU_FOOTER_LANGUAGE: StringName = &"language"
const MENU_FOOTER_CREDITS: StringName = &"credits"
const MENU_FOOTER_RECORDS: StringName = &"records"
const MENU_FOOTER_TUTORIAL: StringName = &"tutorial"
const MENU_FOOTER_SETTINGS: StringName = &"settings"
const MENU_FOOTER_IDS: Array[StringName] = [
	MENU_FOOTER_MUTE, MENU_FOOTER_LANGUAGE, MENU_FOOTER_CREDITS, MENU_FOOTER_RECORDS, MENU_FOOTER_TUTORIAL, MENU_FOOTER_SETTINGS,
]
## 「制作团队」独占页脚上方一行（左对齐、与「M 音效」同一列，热区不重叠），不打乱页脚行本身的排布。
const MENU_CREDITS_ROW_Y: float = 324.0

# —— 暂停（5 行：继续 / 设置 / 教程 / 记录 / 返回主界面）——
const PAUSE_PANEL := Rect2(220.0, 70.0, 200.0, 224.0)
const PAUSE_TITLE_Y: float = 110.0
const PAUSE_TITLE_SIZE: float = 24.0
const PAUSE_FLOURISH_Y: float = 116.0
const PAUSE_ROW_Y0: float = 152.0
const PAUSE_ROW_H: float = 26.0
const PAUSE_ROW_SIZE: float = 13.0
const PAUSE_ROW_RECT_X: float = 236.0
const PAUSE_ROW_RECT_W: float = 168.0
const PAUSE_ROW_RECT_H: float = 24.0
const PAUSE_ROW_RECT_OFFSET_Y: float = -18.0
const PAUSE_FOOTER_Y: float = 278.0
const PAUSE_FOOTER_SIZE: float = 9.0

# —— 设置 ——
const SETTINGS_PANEL := Rect2(120.0, 36.0, 400.0, 288.0)
const SETTINGS_TITLE_Y: float = 66.0
const SETTINGS_TITLE_SIZE: float = 24.0
const SETTINGS_TAB_Y: float = 84.0
const SETTINGS_TAB_SIZE: float = 12.0
const SETTINGS_TAB_SPACING: float = 80.0
const SETTINGS_TAB_RECT_W: float = 64.0
const SETTINGS_TAB_RECT_Y: float = 68.0
const SETTINGS_TAB_RECT_H: float = 24.0
const SETTINGS_TAB_UNDERLINE_Y: float = 89.0
const SETTINGS_TAB_UNDERLINE_W: float = 32.0
const SETTINGS_ROW_Y0: float = 120.0
const SETTINGS_ROW_H: float = 30.0
const SETTINGS_ROW_FONT: float = 13.0
const SETTINGS_ROW_RECT_X: float = 140.0
const SETTINGS_ROW_RECT_W: float = 368.0
const SETTINGS_ROW_RECT_H: float = 24.0
const SETTINGS_ROW_RECT_OFFSET_Y: float = -19.0
const SETTINGS_LABEL_X: float = 152.0
const SETTINGS_SLIDER_X: float = 300.0
const SETTINGS_SLIDER_W: float = 140.0
const SETTINGS_SLIDER_H: float = 8.0
const SETTINGS_SLIDER_CENTER_OFFSET_Y: float = -4.0
const SETTINGS_KNOB_W: float = 8.0
const SETTINGS_KNOB_H: float = 14.0
const SETTINGS_VALUE_X: float = 508.0
const SETTINGS_TOGGLE_CENTER_X: float = 438.0
const SETTINGS_TOGGLE_W: float = 34.0
const SETTINGS_TOGGLE_H: float = 16.0
const SETTINGS_TOGGLE_KNOB: float = 12.0
const SETTINGS_TOGGLE_TEXT_X: float = 472.0
## 选择型设置项（语言）：`◀ 选项 ▶` 居中于滑条与开关所在列。
const SETTINGS_CHOICE_TEXT_X: float = 462.0
const SETTINGS_FOOTER_Y: float = 308.0
const SETTINGS_FOOTER_SIZE: float = 9.0
## 页脚操作提示右对齐（终点 x）：左下角让位给「制作团队」文字按钮，右端避开彩蛋星热区（488 起）。
const SETTINGS_FOOTER_RIGHT_X: float = 484.0
## 面板左下角的「制作团队」文字按钮（与页脚操作提示同一行、靠左）。
const SETTINGS_CREDITS_X: float = 138.0
const SETTINGS_CREDITS_Y: float = 308.0
const SETTINGS_CREDITS_SIZE: float = 10.0
const SETTINGS_CREDITS_RECT := Rect2(132.0, 294.0, 88.0, 20.0)
# —— 设置 · 隐藏作弊入口 ——
## 设置面板右下角内的小星星按钮（16×16 热区 + 低透明度四角星，落在面板内黑色空白区，避开边框与页脚）：
## 仅「体验」页激活并轻微呼吸闪动、可点击：点击显示「作弊模式」行；再次点击隐藏该行并自动关闭作弊模式。
## 纯点击入口：不做悬停变色 / 变亮等鼠标反馈（彩蛋既不显眼也不完全藏住）；其它页签静态不闪动、不可点击。
const SETTINGS_CHEAT_HOTSPOT := Rect2(488.0, 288.0, 16.0, 16.0)
## 彩蛋星形：外接半径 / 常态透明度 / 已揭示透明度 / 呼吸频率与幅度（闪动幅度刻意很小，只是「似乎有东西」）。
const SETTINGS_CHEAT_EGG_RADIUS: float = 5.0
const SETTINGS_CHEAT_EGG_ALPHA: float = 0.30
const SETTINGS_CHEAT_EGG_ALPHA_ACTIVE: float = 0.52
const SETTINGS_CHEAT_EGG_PULSE_HZ: float = 1.4
const SETTINGS_CHEAT_EGG_PULSE_AMP: float = 0.07
## 作弊模式开启后，在其行下方追加的按键提示：基线相对作弊行基线下移 / 相对行标签右缩进（字号 / 颜色）。
## 下移 15px 明显小于行距 30px，让提示更像「作弊模式」的附属小字。
const SETTINGS_CHEAT_HINT_OFFSET_Y: float = 15.0
const SETTINGS_CHEAT_HINT_INDENT: float = 6.0
const SETTINGS_CHEAT_HINT_SIZE: float = 11.0
const SETTINGS_CHEAT_HINT_COLOR := Color("d9a94a")

# —— 教程（5 页分页图文卡：左图示 / 右正文）——
const TUTORIAL_PANEL := Rect2(56.0, 24.0, 528.0, 312.0)
const TUTORIAL_TITLE_Y: float = 62.0
const TUTORIAL_TITLE_SIZE: float = 24.0
const TUTORIAL_PAGE_X: float = 556.0
const TUTORIAL_PAGE_Y: float = 60.0
const TUTORIAL_PAGE_SIZE: float = 12.0
const TUTORIAL_ART_RECT := Rect2(84.0, 96.0, 136.0, 150.0)
const TUTORIAL_TEXT_X: float = 236.0
const TUTORIAL_TEXT_Y: float = 100.0
const TUTORIAL_TEXT_W: float = 336.0
const TUTORIAL_TEXT_SIZE: float = 16.0
## 正文每行字数上限（16px 像素字 × 21 = 336 = 正文栏宽）。
const TUTORIAL_TEXT_MAX_CHARS: int = 21
## 英文正文一行最多字符数（16 号拉丁字 8px/字，`TUTORIAL_TEXT_W` 336 → 42；留 2 字余量）。
const TUTORIAL_TEXT_MAX_CHARS_EN: int = 40
const TUTORIAL_LINE_H: float = 22.0
const TUTORIAL_PARA_GAP: float = 6.0
const TUTORIAL_PREV_RECT := Rect2(80.0, 288.0, 72.0, 20.0)
const TUTORIAL_NEXT_RECT := Rect2(488.0, 288.0, 72.0, 20.0)
const TUTORIAL_NAV_FONT: float = 12.0
const TUTORIAL_NAV_TEXT_OFFSET_Y: float = 15.0
const TUTORIAL_FOOTER_Y: float = 302.0
const TUTORIAL_FOOTER_SIZE: float = 9.0

# —— 处刑记录（模态屏：排序页签 / 汇总 / 7 行列表 / 页脚）——
const RECORDS_PANEL := Rect2(56.0, 24.0, 528.0, 312.0)
const RECORDS_TITLE_Y: float = 60.0
const RECORDS_TITLE_SIZE: float = 24.0
const RECORDS_TAB_Y: float = 86.0
const RECORDS_TAB_SIZE: float = 12.0
const RECORDS_TAB_RECT_W: float = 64.0
const RECORDS_TAB_RECT_H: float = 24.0
const RECORDS_TAB_RECT_Y: float = 68.0
const RECORDS_TAB_UNDERLINE_Y: float = 90.0
const RECORDS_TAB_UNDERLINE_W: float = 32.0
const RECORDS_SUMMARY_Y: float = 108.0
const RECORDS_SUMMARY_SIZE: float = 12.0
const RECORDS_LIST_X: float = 78.0
const RECORDS_LIST_W: float = 484.0
const RECORDS_LIST_Y: float = 122.0
const RECORDS_ROW_H: float = 24.0
const RECORDS_VISIBLE_ROWS: int = 7
const RECORDS_FOOTER_Y: float = 316.0
const RECORDS_FOOTER_SIZE: float = 9.0

# —— 制作团队（模态屏：制作人一行 + 「致谢」分类作者列表）——
const CREDITS_PANEL := Rect2(56.0, 24.0, 528.0, 312.0)
const CREDITS_TITLE_Y: float = 62.0
const CREDITS_TITLE_SIZE: float = 24.0
## 标题下方的分隔细线（与面板同宽内缩）。
const CREDITS_RULE_Y: float = 78.0
const CREDITS_RULE_INSET: float = 24.0
## 左列标签（制作人 / 致谢 / 分类）与右列名单的 x。
const CREDITS_LABEL_X: float = 104.0
const CREDITS_BODY_X: float = 184.0
const CREDITS_FIRST_Y: float = 106.0
## 名单 16 号（凤凰点阵原生 16，不缩放）、分类标签 12 号（缝合像素原生 12）。
const CREDITS_ROW_FONT: float = 16.0
const CREDITS_LABEL_FONT: float = 12.0
## 名单行高 / 分类之间额外留白 / 「致谢」小标题前的留白。
const CREDITS_LINE_H: float = 20.0
const CREDITS_SECTION_GAP: float = 6.0
const CREDITS_THANKS_GAP: float = 10.0
const CREDITS_FOOTER_Y: float = 316.0
const CREDITS_FOOTER_SIZE: float = 9.0
## 名单右边界（英文长名单的可用宽度预算，`credits_test` 按同一数字校验）。
const CREDITS_BODY_RIGHT_X: float = 560.0

# —— 结算 / 结局按钮 ——
const GAMEOVER_PANEL := Rect2(148.0, 40.0, 344.0, 282.0)
const ENDING_PANEL := Rect2(120.0, 30.0, 400.0, 296.0)
const RESULT_BTN_LEFT := Rect2(204.0, 294.0, 108.0, 22.0)
const RESULT_BTN_RIGHT := Rect2(328.0, 294.0, 108.0, 22.0)
const RESULT_BTN_FONT: float = 12.0
const RESULT_BTN_TEXT_OFFSET_Y: float = 15.0


## 主界面页脚项锚点 x：静音 / 语言 / 制作团队为左对齐起点，记录 / 教程 / 设置为右对齐文字终点。
static func menu_footer_x(id: StringName) -> float:
	match id:
		MENU_FOOTER_MUTE:
			return MENU_LEFT_FOOTER_X
		MENU_FOOTER_LANGUAGE:
			return MENU_LANGUAGE_X
		MENU_FOOTER_CREDITS:
			return MENU_LEFT_FOOTER_X
		MENU_FOOTER_RECORDS:
			return MENU_RECORDS_X
		MENU_FOOTER_TUTORIAL:
			return MENU_TUTORIAL_X
		MENU_FOOTER_SETTINGS:
			return MENU_RIGHT_FOOTER_X
	return 0.0


## 页脚项基线 y：「制作团队」单独占页脚上方一行，其余都在页脚行。
static func menu_footer_y(id: StringName) -> float:
	return MENU_CREDITS_ROW_Y if id == MENU_FOOTER_CREDITS else MENU_FOOTER_Y


## 页脚项是否右对齐（静音、语言与制作团队左对齐，其余右对齐）。
static func menu_footer_align_right(id: StringName) -> bool:
	return id != MENU_FOOTER_MUTE and id != MENU_FOOTER_LANGUAGE and id != MENU_FOOTER_CREDITS


## 页脚项热区（`w` 为实测字宽；`rise` 为菜单文字淡出 / 上移的纵向偏移；`y` 为基线）。
static func menu_footer_rect(x: float, w: float, align_right: bool, rise: float = 0.0, y: float = MENU_FOOTER_Y) -> Rect2:
	var left: float = x - w if align_right else x
	return Rect2(left - MENU_FOOTER_HIT_PAD_X, y + rise + MENU_FOOTER_HIT_TOP,
		w + MENU_FOOTER_HIT_PAD_X * 2.0, MENU_FOOTER_HIT_H)


## 设置页某页签的页签中心 x（0 音频 / 1 画面 / 2 体验）。
static func settings_tab_x(tab: int) -> float:
	return 320.0 + float(tab - 1) * SETTINGS_TAB_SPACING


## 设置页页签点击热区。
static func settings_tab_rect(tab: int) -> Rect2:
	return Rect2(settings_tab_x(tab) - SETTINGS_TAB_RECT_W * 0.5, SETTINGS_TAB_RECT_Y, SETTINGS_TAB_RECT_W, SETTINGS_TAB_RECT_H)


## 设置页第 i 行的基线 y。
static func settings_row_y(index: int) -> float:
	return SETTINGS_ROW_Y0 + float(index) * SETTINGS_ROW_H


## 设置页第 i 行的点击 / 悬停热区。
static func settings_row_rect(index: int) -> Rect2:
	return Rect2(SETTINGS_ROW_RECT_X, settings_row_y(index) + SETTINGS_ROW_RECT_OFFSET_Y, SETTINGS_ROW_RECT_W, SETTINGS_ROW_RECT_H)


## 暂停列表第 i 行的基线 y。
static func pause_row_y(index: int) -> float:
	return PAUSE_ROW_Y0 + float(index) * PAUSE_ROW_H


## 暂停列表第 i 行的点击 / 悬停热区。
static func pause_row_rect(index: int) -> Rect2:
	return Rect2(PAUSE_ROW_RECT_X, pause_row_y(index) + PAUSE_ROW_RECT_OFFSET_Y, PAUSE_ROW_RECT_W, PAUSE_ROW_RECT_H)


## 结算 / 结局按钮的文字基线 y。
static func result_button_text_y(rect: Rect2) -> float:
	return rect.position.y + RESULT_BTN_TEXT_OFFSET_Y


## 记录屏排序页签中心 x（0 按分数 / 1 按时间）。
static func record_tab_x(tab: int) -> float:
	return 278.0 + float(tab) * 84.0


## 记录屏排序页签点击 / 悬停热区。
static func record_tab_rect(tab: int) -> Rect2:
	return Rect2(record_tab_x(tab) - RECORDS_TAB_RECT_W * 0.5, RECORDS_TAB_RECT_Y, RECORDS_TAB_RECT_W, RECORDS_TAB_RECT_H)


## 记录屏第 `slot` 个可视行的行区域（从 `RECORDS_LIST_Y` 起）。
static func record_row_rect(slot: int) -> Rect2:
	return Rect2(RECORDS_LIST_X, RECORDS_LIST_Y + float(slot) * RECORDS_ROW_H, RECORDS_LIST_W, RECORDS_ROW_H)