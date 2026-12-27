class_name HudCountdown
extends PanelContainer
## Big seconds at the top, with a line under them that says what they are for.


func show_left(seconds: int, words: String, urgent: bool) -> void:
	(%Seconds as Label).text = str(seconds)
	(%Words as Label).text = words
	(%Words as Label).theme_type_variation = &"WarningText" if urgent else &""
	show()
