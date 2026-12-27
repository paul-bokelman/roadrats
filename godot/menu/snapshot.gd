class_name Snapshot
extends Control
## A flash, and a photo with a white edge and a few words falls onto the screen, a little crooked.

signal landed

const FLASH := 0.5                    ## seconds until it is gone
const FALLS := 0.45
const FROM := 1.7                     ## times as big
const TILTS := 5.0                    ## degrees it lies crooked
const TURNS := 14.0                   ## degrees it still turns while it falls
const LATE := 0.12

@onready var _flash: Panel = %Flash
@onready var _photo: Control = %Photo


func _ready() -> void:
	_photo.modulate.a = 0.0
	_flash.modulate.a = 0.0


func show_picture(picture: Texture2D, words: String) -> void:
	(%Picture as TextureRect).texture = picture
	(%Words as Label).text = words
	await get_tree().process_frame          # (its size is known then)
	_photo.pivot_offset = _photo.size * 0.5
	_photo.scale = Vector2.ONE * FROM
	_photo.rotation_degrees = TILTS + TURNS
	_flash.modulate.a = 1.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_flash, ^"modulate:a", 0.0, FLASH).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_photo, ^"modulate:a", 1.0, FALLS * 0.3).set_delay(LATE)
	tween.tween_property(_photo, ^"scale", Vector2.ONE, FALLS).set_delay(LATE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(landed.emit).set_delay(LATE + FALLS * 0.5)      # (it has touched the board; then it only settles)
	tween.tween_property(_photo, ^"rotation_degrees", TILTS, FALLS).set_delay(LATE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
