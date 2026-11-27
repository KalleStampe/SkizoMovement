extends Button
signal retry_requested



func _on_pressed() -> void:
	retry_requested.emit()
