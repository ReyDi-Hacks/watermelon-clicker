extends Control

# Функция запускается при нажатии на кнопку СТАРТ
func _on_start_button_pressed() -> void:
	# Теперь переключаемся сначала на экран загрузки!
	get_tree().change_scene_to_file("res://loading_screen.tscn")


# Функция запускается при нажатии на кнопку ВЫХОД
func _on_exit_button_pressed() -> void:
	get_tree().quit() # Полностью закрывает игру
