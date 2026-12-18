class_name UiContext
extends RefCounted
## 界面屏共享上下文：字体、贴图与游戏对象引用（由 `UiRoot` 一次性装配，屏幕不各自 `get_node`）。

## `Game` autoload 脚本类型（autoload 名与 `class_name` 不能同名，故经预载常量作静态类型，界面直接调命令方法）。
const GameScript := preload("res://game/game.gd")

var fonts: Dictionary[StringName, FontFile] = {}
var ui_tex: Texture2D = null
var crown_tex: Texture2D = null
var exec_tex: Texture2D = null
var sim: Simulation = null
var game: GameScript = null
var flow: GameFlow = null


func settings() -> GameSettings:
	if flow == null:
		return null
	return flow.settings
