extends Control

# Скорость заполнения полосы (чем меньше число, тем медленнее загрузка)
var loading_speed: float = 40.0 
var current_progress: float = 0.0

@onready var loading_bar: ProgressBar = $LoadingBar

func _ready() -> void:
	loading_bar.max_value = 100.0
	loading_bar.value = 0.0

func _process(delta: float) -> void:
	# Плавно прибавляем проценты каждый кадр
	if current_progress < 100.0:
		current_progress += loading_speed * delta
		loading_bar.value = current_progress
	else:
		# Как только дошло до 100% — открываем саму игру с арбузом!
		set_process(false) # Отключаем повторение функции, чтобы не вызывать ошибку
		get_tree().change_scene_to_file("res://main.tscn")
