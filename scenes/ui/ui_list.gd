class_name UiList
extends RefCounted
## 行列表焦点模型：行数、当前焦点、环绕移动与悬停定位（暂停 / 结算 / 设置 / 页签共用）。

var count: int = 0
var index: int = 0
var wrap_around: bool = true


func set_count(n: int) -> void:
	count = maxi(0, n)
	index = clampi(index, 0, maxi(0, count - 1))


func move(delta: int) -> bool:
	if count <= 0:
		return false
	var next: int = index + delta
	if wrap_around:
		next = posmod(next, count)
	else:
		next = clampi(next, 0, count - 1)
	if next == index:
		return false
	index = next
	return true


func select(row: int) -> bool:
	if row < 0 or row >= count:
		return false
	if row == index:
		return false
	index = row
	return true
