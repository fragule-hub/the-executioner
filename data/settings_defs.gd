class_name SettingsDefs
extends RefCounted
## 设置 schema：分组、标签 key、类型、范围、步长与默认值。
## 设置界面按本表生成行；`GameSettings` 的字段与 key 一一对应；数值默认 100% 保持既有听感。
## 标签只存 key（`label_key`），显示时由 `Loc.t()` 取词。

enum Kind { TOGGLE, SLIDER, CHOICE }
enum Section { AUDIO, VIDEO, EXPERIENCE }

## 设置项 key。
const KEY_MASTER: StringName = &"audio.master"
const KEY_MUSIC: StringName = &"audio.music"
const KEY_SFX: StringName = &"audio.sfx"
const KEY_MUTED: StringName = &"audio.muted"
const KEY_FULLSCREEN: StringName = &"display.fullscreen"
## CRT 全屏后处理：开关 + 强度（0–100%，步长 10）。关闭时整层隐藏，强度 0 等效关闭。
const KEY_CRT_ENABLED: StringName = &"display.crt"
const KEY_CRT_INTENSITY: StringName = &"display.crt_intensity"
const KEY_SHAKE: StringName = &"comfort.shake"
const KEY_FLASH: StringName = &"comfort.flash"
## 界面语言：值为「语言表序号」（`LocaleDefs.LOCALES`），首次启动按系统语言确定并落盘。
const KEY_LANGUAGE: StringName = &"ui.language"
const KEY_AUTO_PAUSE: StringName = &"flow.auto_pause"
## 隐藏项：作弊模式（设置面板右下角小星星揭示后才显示行；非持久化，只在本次运行内记住）。
const KEY_CHEAT_MODE: StringName = &"cheat.enabled"

const SECTIONS: Array[Section] = [Section.AUDIO, Section.VIDEO, Section.EXPERIENCE]
const SECTION_LABEL_KEYS: Dictionary[Section, StringName] = {
	Section.AUDIO: &"settings.tab_audio",
	Section.VIDEO: &"settings.tab_video",
	Section.EXPERIENCE: &"settings.tab_experience",
}


## 一个设置项的定义。
class Item:
	extends RefCounted
	var key: StringName
	var section: Section
	## 标签文案 key（显示时 `Loc.t(label_key)`）。
	var label_key: StringName
	var kind: Kind
	var min_value: float
	var max_value: float
	var step: float
	var default_value: float
	var unit: String
	## 是否随 `user://settings.cfg` 持久化；`false` 的项只在本次运行内记住，读档恒回默认、存盘不写入。
	var persistent: bool

	func _init(p_key: StringName, p_section: Section, p_label_key: StringName, p_kind: Kind,
			p_min: float, p_max: float, p_step: float, p_default: float, p_unit: String = "",
			p_persistent: bool = true) -> void:
		key = p_key
		section = p_section
		label_key = p_label_key
		kind = p_kind
		min_value = p_min
		max_value = p_max
		step = p_step
		default_value = p_default
		unit = p_unit
		persistent = p_persistent


static var _items: Array[Item] = []


static func _build() -> void:
	if not _items.is_empty():
		return
	_items = [
		Item.new(KEY_MASTER, Section.AUDIO, &"settings.item_master", Kind.SLIDER, 0.0, 100.0, 5.0, 100.0, "%"),
		Item.new(KEY_MUSIC, Section.AUDIO, &"settings.item_music", Kind.SLIDER, 0.0, 100.0, 5.0, 100.0, "%"),
		Item.new(KEY_SFX, Section.AUDIO, &"settings.item_sfx", Kind.SLIDER, 0.0, 100.0, 5.0, 100.0, "%"),
		Item.new(KEY_MUTED, Section.AUDIO, &"settings.item_muted", Kind.TOGGLE, 0.0, 1.0, 1.0, 0.0),
		Item.new(KEY_FULLSCREEN, Section.VIDEO, &"settings.item_fullscreen", Kind.TOGGLE, 0.0, 1.0, 1.0, 0.0),
		Item.new(KEY_CRT_ENABLED, Section.VIDEO, &"settings.item_crt", Kind.TOGGLE, 0.0, 1.0, 1.0, 1.0),
		Item.new(KEY_CRT_INTENSITY, Section.VIDEO, &"settings.item_crt_intensity", Kind.SLIDER, 0.0, 100.0, 10.0, 30.0, "%"),
		Item.new(KEY_SHAKE, Section.VIDEO, &"settings.item_shake", Kind.SLIDER, 0.0, 100.0, 10.0, 100.0, "%"),
		Item.new(KEY_FLASH, Section.VIDEO, &"settings.item_flash", Kind.SLIDER, 0.0, 100.0, 10.0, 100.0, "%"),
		Item.new(KEY_LANGUAGE, Section.EXPERIENCE, &"settings.item_language", Kind.CHOICE, 0.0, float(LocaleDefs.count() - 1), 1.0, 0.0),
		Item.new(KEY_AUTO_PAUSE, Section.EXPERIENCE, &"settings.item_auto_pause", Kind.TOGGLE, 0.0, 1.0, 1.0, 1.0),
		Item.new(KEY_CHEAT_MODE, Section.EXPERIENCE, &"settings.item_cheat", Kind.TOGGLE, 0.0, 1.0, 1.0, 0.0, "", false),
	]


## 全部设置项（固定顺序，也是设置页行顺序）。
static func items() -> Array[Item]:
	_build()
	return _items


static func item(key: StringName) -> Item:
	_build()
	for it: Item in _items:
		if it.key == key:
			return it
	return null


static func section_items(section: Section) -> Array[Item]:
	_build()
	var out: Array[Item] = []
	for it: Item in _items:
		if it.section == section:
			out.append(it)
	return out


static func section_label_key(section: Section) -> StringName:
	return SECTION_LABEL_KEYS.get(section, &"")


## 选择型设置项的选项文案 key（目前只有「语言」）：存档里存的是序号。
static func choice_label_keys(key: StringName) -> Array[StringName]:
	if key == KEY_LANGUAGE:
		return LocaleDefs.LABEL_KEYS
	return []