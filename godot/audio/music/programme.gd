class_name Programme
extends RefCounted
## What a station or a jukebox plays, round and round. Where it is follows from the clock alone, so whoever tunes in, walks
## up or joins late hears the same bar as everybody else.

class Slot:
	var stream: AudioStream
	var from: float                     ## seconds into it


class _Piece:
	var stream: AudioStream
	var begins: float
	var ends: float


var length := 0.0                       ## seconds, once round
var starts_at := 0.0                    ## how far into the round it is when the clock begins

var _pieces: Array[_Piece] = []


## silence: seconds of nothing after it.
func add(stream: AudioStream, silence: float) -> void:
	var piece := _Piece.new()
	piece.stream = stream
	piece.begins = length
	piece.ends = length + stream.get_length()
	length = piece.ends + silence
	_pieces.append(piece)


func is_empty() -> bool:
	return _pieces.is_empty()


## What plays at that time; null: nothing.
func at(seconds: float) -> Slot:
	if is_empty():
		return null
	var now := fposmod(seconds + starts_at, length)
	for piece: _Piece in _pieces:
		if now >= piece.begins and now < piece.ends:
			var slot := Slot.new()
			slot.stream = piece.stream
			slot.from = now - piece.begins
			return slot
	return null
