class_name CreditsDefs
extends RefCounted
## 致谢界面数据（纯数据，不碰引擎）：制作人一行 + 「素材作者」下按类别列作者。
## 全部是文案 key；`body_key` 的单元格内用 `Loc.LINE_SEP`（`|`）分行，中英行数可不同。
## 作者名单与 `docs/VERSION.md`「素材来源与许可」、`docs/DESIGN.md` §7.5 一致；字体按要求只写字体名。

const TITLE_KEY: StringName = &"credits.title"
const FOOTER_KEY: StringName = &"credits.footer"
## 「制作人」标签与姓名。
const PRODUCER_LABEL_KEY: StringName = &"credits.producer_label"
const PRODUCER_NAME_KEY: StringName = &"credits.producer_name"
## 「致谢」小标题。
const THANKS_LABEL_KEY: StringName = &"credits.thanks_label"


## 一条致谢：分类标签 key + 作者名单 key（名单可多行）。
class EntryDef:
	extends RefCounted
	var label_key: StringName = &""
	var body_key: StringName = &""

	func _init(p_label_key: StringName, p_body_key: StringName) -> void:
		label_key = p_label_key
		body_key = p_body_key


static var _entries: Array[EntryDef] = []


static func _build() -> void:
	if not _entries.is_empty():
		return
	_entries = [
		EntryDef.new(&"credits.sec_art", &"credits.art"),
		EntryDef.new(&"credits.sec_sfx", &"credits.sfx"),
		EntryDef.new(&"credits.sec_music", &"credits.music"),
		EntryDef.new(&"credits.sec_font", &"credits.font"),
	]


static func entries() -> Array[EntryDef]:
	_build()
	return _entries


static func entry(index: int) -> EntryDef:
	_build()
	if index < 0 or index >= _entries.size():
		return null
	return _entries[index]


static func count() -> int:
	_build()
	return _entries.size()