@tool
class_name BevelCollisionFingerprint extends RefCounted

# Matches the editor's little-endian collision fingerprints.
var _value := -3750763034362895579
var _bytes := PackedByteArray()


func _init() -> void:
	_bytes.resize(8)


func integer(value: int) -> void:
	_bytes.encode_s64(0, value)
	_mix()


func double_value(value: float) -> void:
	_bytes.encode_double(0, value)
	_mix()


func float_value(value: float) -> void:
	_bytes.encode_float(0, value)
	_bytes.encode_u32(4, 0)
	_mix()


func integers(values: PackedInt64Array) -> void:
	integer(values.size())

	for value in values:
		integer(value)


func finish() -> String:
	_bytes.encode_s64(0, _value)
	_bytes.reverse()

	return _bytes.hex_encode()


func _mix() -> void:
	for byte in _bytes:
		_value = (_value ^ byte) * 0x100000001b3
