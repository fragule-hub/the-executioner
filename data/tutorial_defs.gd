class_name TutorialDefs
extends RefCounted
## 教程界面页表（纯数据）：5 页分页图文卡——每页标题 key、正文段落（每段一个 key，多行用 `|` 分隔）、
## 末页金色寄语 key 与左侧图示 id。文案本体在 `data/locale/strings.csv`，由 `Loc.t / Loc.lines` 取词。
## `DrawUtils.draw_text` 为单行绘制，所以中英断行都写在 CSV 单元格里（中英行数可不同）。

## 页数。
const PAGE_COUNT: int = 5

## 左侧图示 id。
const ART_FIELD: StringName = &"field"
const ART_HONOR: StringName = &"honor"
const ART_ARMOR: StringName = &"armor"
const ART_NOBLE: StringName = &"noble"
const ART_KING: StringName = &"king"


## 一页教程的定义（全部是文案 key，不存字面量）。
class PageDef:
	extends RefCounted
	## 顶部主题标题 key。
	var title_key: StringName = &""
	## 正文段落 key 列表：每个 key 一段，段内行用 `Loc.LINE_SEP` 分隔。
	var para_keys: Array[StringName] = []
	## 末页金色寄语 key（空 = 无）。
	var closing_key: StringName = &""
	## 左侧图示 id（`ART_*`）。
	var art: StringName = &""

	func _init(p_title_key: StringName, p_para_keys: Array[StringName], p_closing_key: StringName, p_art: StringName) -> void:
		title_key = p_title_key
		para_keys = p_para_keys
		closing_key = p_closing_key
		art = p_art


static var _pages: Array[PageDef] = []


static func _build() -> void:
	if not _pages.is_empty():
		return
	_pages = [
		PageDef.new(&"tutorial.p1.title", [
			&"tutorial.p1.para1", &"tutorial.p1.para2", &"tutorial.p1.para3",
		], &"", ART_FIELD),
		PageDef.new(&"tutorial.p2.title", [&"tutorial.p2.para1", &"tutorial.p2.para2"], &"", ART_HONOR),
		PageDef.new(&"tutorial.p3.title", [&"tutorial.p3.para1", &"tutorial.p3.para2"], &"", ART_ARMOR),
		PageDef.new(&"tutorial.p4.title", [&"tutorial.p4.para1", &"tutorial.p4.para2"], &"", ART_NOBLE),
		PageDef.new(&"tutorial.p5.title", [&"tutorial.p5.para1", &"tutorial.p5.para2"], &"tutorial.p5.closing", ART_KING),
	]


## 全部页（固定顺序）。
static func pages() -> Array[PageDef]:
	_build()
	return _pages


## 第 index 页；越界返回 null。
static func page(index: int) -> PageDef:
	_build()
	if index < 0 or index >= _pages.size():
		return null
	return _pages[index]