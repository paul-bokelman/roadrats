class_name PlainReader
## Reads plain data (from a save file or another machine) without trusting it: anything missing or of the wrong
## type clears `ok` and gives an empty value, so check `ok` once after reading everything.

var ok := true

var _data: Dictionary = {}


func _init(data: Variant) -> void:
	if data is Dictionary:
		_data = data
	else:
		ok = false


## A whole number. JSON turns every number into a float, so 3.0 is fine and 3.5 is not.
func whole(key: String, least: int, most: int) -> int:
	var value: Variant = _data.get(key)
	if value is int or (value is float and is_finite(value as float) and floorf(value as float) == value):
		var number := int(value)
		if number >= least and number <= most:
			return number
	ok = false
	return least


## A whole number of zero or more: money, counts, times.
func amount(key: String) -> int:
	return whole(key, 0, 1 << 53)


## Any number that is one, such as a time or a distance.
func number(key: String, least := -1e12, most := 1e12) -> float:
	var value: Variant = _data.get(key)
	if (value is int or value is float) and is_finite(value as float) and value >= least and value <= most:
		return value
	ok = false
	return clampf(0.0, least, most)


func flag(key: String) -> bool:
	var value: Variant = _data.get(key)
	if value is bool:
		return value
	ok = false
	return false


func text(key: String) -> String:
	var value: Variant = _data.get(key)
	if value is String:
		return value
	ok = false
	return ""


func list(key: String) -> Array:
	var value: Variant = _data.get(key)
	if value is Array:
		return value
	ok = false
	return []


## Plain data within the data, to be read by a reader of its own.
func dictionary(key: String) -> Dictionary:
	var value: Variant = _data.get(key)
	if value is Dictionary:
		return value
	ok = false
	return {}


func ids(key: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for value: Variant in list(key):
		if value is String or value is StringName:
			out.append(StringName(value))
		else:
			ok = false
	return out


func wholes(key: String) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in list(key):
		if value is int or value is float:
			out.append(int(value))
		else:
			ok = false
	return out


## The opposite of ids(): plain strings, which JSON and messages both carry.
static func texts(names: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in names:
		out.append(String(id))
	return out
