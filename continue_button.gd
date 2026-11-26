extends Button
signal continue_requested

func _on_pressed() -> void:
	continue_requested.emit()
