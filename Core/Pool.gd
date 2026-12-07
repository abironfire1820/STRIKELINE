extends RefCounted
class_name ObjectPool

# Reuses pre-created objects and invokes an optional reset hook before reuse.

var _available: Array[Variant] = []
var _checked_out: Array[Variant] = []
var _capacity: int = 0


func _init(items: Array[Variant] = []) -> void:
	_capacity = items.size()
	for item: Variant in items:
		if item == null:
			push_error("ObjectPool: initial items must not contain null")
			_available.clear()
			_capacity = 0
			return
		_available.append(item)


func acquire() -> Variant:
	if _available.is_empty():
		return null
	var item: Variant = _available.pop_back()
	_checked_out.append(item)
	return item


func release(item: Variant) -> bool:
	var checked_out_index: int = _checked_out.find(item)
	if item == null or checked_out_index < 0:
		return false
	_checked_out.remove_at(checked_out_index)
	if item is Object and item.has_method("reset_for_pool"):
		item.call("reset_for_pool")
	_available.append(item)
	return true


func available_count() -> int:
	return _available.size()


func checked_out_count() -> int:
	return _checked_out.size()


func capacity() -> int:
	return _capacity
