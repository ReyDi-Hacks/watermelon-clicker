extends Control

# Базовые переменные экономики
var current_weight: int = 0
var click_power: int = 500000
var current_boost: float = 1.0 # RPG-множитель от лиг из ТЗ

# Базовые переменные энергии
var max_energy: float = 100.0
var current_energy: float = 100.0
var energy_regen_speed: float = 1.0 

# Данные текущей лиги
var current_prefix: String = "[Росток] 🌱"
var prefix_color: String = "#888888" 

# --- ПРОКАЧКА КЛИКА (ТАП-РОСТ) ---
var click_level: int = 1
var click_price: int = 50

# --- МАССИВЫ ДАННЫХ ПЛАНТАЦИИ СТРОГО ПО ТВОЕЙ ТАБЛИЦЕ ТЗ ---
var current_tier_index: int = 0 # Какой тир грядок сейчас качает игрок (от 0 до 8)

# Списки имен, цен и доходов для всех 9 строчек твоей таблицы:
var tier_names: Array = ["Слоты №1-2", "Слоты №3-5", "Слоты №6-10", "Слоты №11-20", "Слоты №21-30", "Слоты №31-40", "Слоты №41-45", "Слоты №46-50", "UPGRADE MAX"]
var tier_prices: Array = [2500, 40000, 350000, 5000000, 80000000, 1500000000, 25000000000, 300000000000, 2000000000000]
var tier_incomes: Array = [4, 20, 80, 500, 4000, 35000, 250000, 2000000, 20000000]

# Переменные текущих купленных грядок
var owned_beds_per_tier: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0] # Сколько штук куплено в каждом тире
var current_passive_income: int = 0 # Текущий общий пассивный доход в секунду
  
# Максимальный (рекордный) вес, набранный за всё время. 
# Нужен для расчёта Лиги, чтобы ранг не понижался при покупках на плантации.
var max_weight: int = 0


# RPG-ресурсы в инвентаре (из таблицы ТЗ Рынка)
var resource_soil: int = 0
var resource_fertilizer: int = 0
var resource_seeds: int = 5 

# Динамический массив (ящик) для хранения писем в памяти игры
var player_mail_box: Array = []

# --- ССЫЛКИ НА ИНТЕРФЕЙС И ЭКРАНЫ ---
@onready var weight_label: Label = $ClickerScreen/WeightLabel
@onready var league_label: Label = $ClickerScreen/LeagueLabel
@onready var watermelon_button: TextureButton = $ClickerScreen/WatermelonButton
@onready var energy_bar: ProgressBar = $EnergyBar

@onready var clicker_screen: Control = $ClickerScreen
@onready var inventory_screen: Control = $InventoryScreen
@onready var clans_screen: Control = $ClansScreen
@onready var friends_screen: Control = $FriendsScreen
@onready var profile_screen: Control = $ProfileScreen
@onready var market_screen: Control = $MarketScreen
@onready var rating_screen: Control = $RatingScreen
@onready var planta_screen: Control = $PlantaScreen
@onready var mail_screen: Control = $MailScreen # Ссылка на новый экран почты

@onready var social_panel: Panel = $SocialPanel
@onready var menu_panel: Panel = $MenuPanel
@onready var mail_list: VBoxContainer = $MailScreen/ScrollContainer/MailList # Наш список писем
@onready var red_dot: Panel = $ClickerScreen/MailOpenButton/RedDot

#Плантация
@onready var upgrade_click_button: Button = $PlantaScreen/Panel/ShopList/UpgradeClickButton
@onready var upgrade_auto_button: Button = $PlantaScreen/Panel/ShopList/UpgradeAutoButton

@onready var passive_income_label: Label = $ClickerScreen/PassiveIncomeLabel


func _ready() -> void:
	energy_bar.max_value = max_energy
	_show_screen(clicker_screen)
	
		# Симулируем получение разных типов писем при первом входе для теста систем:
	var already_received_news = _load_game_data()
	if not already_received_news:
		# 1. Письмо-Новость (Тип: Новости)
		_send_mail("📢 ОБНОВЛЕНИЕ v1.2", "Добавлена система умной MMO-почты со сроком хранения писем 30 дней!", 0, true, "2026-05-10")
		
		# 2. Письмо-Подарок от друга (Тип: Социалка)
		_send_mail("🤝 ПОДАРКИ ОТ ДРУЗЕЙ", "Твой друг прислал тебе сочную Лейку для полива бахчи!", 500, false, "2026-05-15")
		
		_save_game_data()

	
	# Проверяем почтовый ящик на протухшие письма при запуске
	_check_and_clear_old_mail()
	
	_update_ui()
	
	var passive_timer = Timer.new()
	passive_timer.wait_time = 1.0 
	passive_timer.autostart = true
	passive_timer.timeout.connect(_on_passive_tick)
	add_child(passive_timer)

	# ИСПРАВЛЕННОЕ МИГАНИЕ ДЛЯ PANEL:
	if red_dot:
		var dot_tween = create_tween().set_loops()
		dot_tween.tween_property(red_dot, "self_modulate:a", 0.1, 0.6).set_trans(Tween.TRANS_SINE)
		dot_tween.tween_property(red_dot, "self_modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)



func _process(delta: float) -> void:
	if current_energy < max_energy:
		current_energy = min(max_energy, current_energy + energy_regen_speed * delta)
		energy_bar.value = current_energy

func _update_ui() -> void:
	var tier_max_passive: Array = [8, 68, 468, 5468, 45468, 395468, 1645468, 11645468, 1011645468]
	weight_label.text = "Вес бахчи: " + str(current_weight) + " г"
	passive_income_label.text = "Пассивный доход: +" + str(current_passive_income) + " г/сек"
	league_label.text = "Лига: " + current_prefix + " (x" + str(current_boost) + ")"
	league_label.modulate = Color(prefix_color) 
	energy_bar.value = current_energy
	
		# Обновляем текст кнопок магазина улучшений
	if upgrade_click_button and upgrade_auto_button:
		upgrade_click_button.text = "🍉 ТАП-РОСТ [Ур. " + str(click_level) + "]\nЦена: " + str(click_price) + " г"
		
		# Показываем текущую грядку для покупки из таблицы ТЗ
			# Массив максимального пассива для каждой грядки из таблицы
	
	# Если текущая грядка забита под завязку, переключаем на следующую
	if current_tier_index < tier_names.size():
		var current_passive = owned_beds_per_tier[current_tier_index] * tier_incomes[current_tier_index]
		if current_passive >= tier_max_passive[current_tier_index] and current_tier_index < tier_names.size() - 1:
			current_tier_index += 1
	if current_tier_index < tier_names.size():
		upgrade_auto_button.text = "🚜 КУПИТЬ: " + tier_names[current_tier_index] + " (" + str(owned_beds_per_tier[current_tier_index]) + " шт)\nЦена: " + str(tier_prices[current_tier_index]) + " г (+" + str(tier_incomes[current_tier_index]) + " г/сек)"
	else:
			upgrade_auto_button.text = "👑 ПЛАНТАЦИЯ ПРОКАЧАНА НА MAX!"

	
	
	_render_mail_ui()
	
	# ИСПРАВЛЕННОЕ СКРЫТИЕ ТОЧКИ:
	if red_dot:
		red_dot.visible = player_mail_box.size() > 0


func _on_watermelon_button_pressed() -> void:
	if current_energy >= 1.0:
		current_energy -= 1.0
		var total_click = int(click_power * current_boost)
		current_weight += total_click
		_spawn_floating_text(total_click)
		_check_league() 
		_update_ui()
		_animate_click()
		
	_check_league()
	
	# Вставляем проверку рекорда ПЕРЕД обновлением экрана:
	if current_weight > max_weight:
		max_weight = current_weight
		
	_update_ui()
	_animate_click()


func _on_passive_tick() -> void:
	# 1. Перед начислением зануляем доход и считаем его заново по массиву грядок
	current_passive_income = 0
	for i in range(owned_beds_per_tier.size()):
		if i < tier_incomes.size():
			current_passive_income += owned_beds_per_tier[i] * tier_incomes[i]
			
	# 2. Если доход есть, прибавляем его к весу и рекорду лиги
	if current_passive_income > 0:
		current_weight += current_passive_income
		
		if current_weight > max_weight:
			max_weight = current_weight
			
		_animate_click() # Твоя анимация дёргания арбуза
		_update_ui()     # Обновляем все тексты на экране




# --- 📩 СИСТЕМА УМНОЙ ПОЧТЫ И СРОКА ХРАНЕНИЯ 30 ДНЕЙ ---

# Функция генерации нового письма в память игры
func _send_mail(title: String, body: String, reward_amount: int, is_news: bool, custom_date: String = "") -> void:
	var mail_date = custom_date
	if mail_date == "":
		var datetime = Time.get_date_dict_from_system()
		mail_date = str(datetime.year) + "-" + str(datetime.month) + "-" + str(datetime.day)
		
	var new_mail = {
		"title": title,
		"body": body,
		"reward": reward_amount,
		"is_news": is_news,
		"date": mail_date
	}
	player_mail_box.append(new_mail)
	_update_ui()

# Логика удаления писем, которые лежат в ящике больше 30 дней
func _check_and_clear_old_mail() -> void:
	var current_time_unix = Time.get_unix_time_from_system()
	var thirty_days_in_seconds = 30 * 24 * 60 * 60 # 30 дней в секундах
	
	var valid_mail = []
	for mail in player_mail_box:
		var date_parts = mail["date"].split("-")
		if date_parts.size() == 3:
			var mail_time_dict = {"year": int(date_parts[0]), "month": int(date_parts[1]), "day": int(date_parts[2]), "hour": 0, "minute": 0, "second": 0}
			var mail_time_unix = Time.get_unix_time_from_datetime_dict(mail_time_dict)
			
			# Если письму меньше 30 дней — оставляем, иначе стираем
			if current_time_unix - mail_time_unix < thirty_days_in_seconds:
				valid_mail.append(mail)
			else:
				print("Письмо '" + mail["title"] + "' автоматически удалено по истечении 30 дней!")
		else:
			valid_mail.append(mail)
			
	player_mail_box = valid_mail

# Сборка плашек писем на экране Почты
# Создание визуальных плашек писем на экране Почты (Улучшенная читаемость)
# Создание визуальных плашек писем на экране Почты (Исправлено наложение на кнопку)
# Создание визуальных плашек писем на экране Почты (Идеальное выравнивание)
# Создание визуальных плашек писем на экране Почты (Идеальный финальный визуал кнопок и шрифта)
# Создание визуальных плашек писем на экране Почты (Идеальные отступы и читаемость)
# Создание визуальных плашек писем на экране Почты (Стабильный фикс разделения наград)
# Создание визуальных плашек писем на экране Почты (Идеальный финальный визуал строк)
func _render_mail_ui() -> void:
	if not mail_list: return
	
	for child in mail_list.get_children():
		child.queue_free()
		
	for i in range(player_mail_box.size()):
		var mail = player_mail_box[i]
		var mail_panel = Panel.new()
		mail_panel.custom_minimum_size = Vector2(480, 190) # Увеличили высоту до 190 для полного простора
		
		var mail_text = Label.new()
		mail_text.position = Vector2(15, 12)
		mail_text.custom_minimum_size = Vector2(450, 160) # Растянули текстовую зону вниз, чтобы строки не сжимались
		
		mail_text.add_theme_font_size_override("font_size", 22)
		mail_text.add_theme_constant_override("outline_size", 5)
		mail_text.add_theme_color_override("font_outline_color", Color.BLACK)
		mail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		
		if mail["is_news"]:
			mail_panel.modulate = Color("#70A0FF")
			mail_text.text = mail["title"] + "  [ Срок: 30д ]\n" + mail["body"] + "\n\n📅 Дата: " + mail["date"]
			
			var read_button = Button.new()
			read_button.text = "ПРОЧИТАНО"
			read_button.custom_minimum_size = Vector2(140, 38)
			read_button.position = Vector2(325, 135) # Спустили кнопку пониже в самый подвал
			var mail_index = i
			read_button.pressed.connect(func():
				player_mail_box.remove_at(mail_index)
				_update_ui()
			)
			mail_panel.add_child(read_button)
			
		else:
			mail_panel.modulate = Color("#FFE080")
			
			if int(mail["reward"]) == 0:
				mail_text.text = mail["title"] + "  [ Срок: 30д ]\n" + mail["body"] + "\n\n📅 Дата: " + mail["date"]
				
				var ok_button = Button.new()
				ok_button.text = "ОК"
				ok_button.custom_minimum_size = Vector2(140, 38)
				ok_button.position = Vector2(325, 135) # Идеально ровно в самом низу
				var mail_index = i
				ok_button.pressed.connect(func():
					player_mail_box.remove_at(mail_index)
					_update_ui()
				)
				mail_panel.add_child(ok_button)
			else:
				# Добавили пустые переносы строк \n\n перед наградой и датой, чтобы раздвинуть их вниз
				mail_text.text = mail["title"] + "  [ Срок: 30д ]\n" + mail["body"] + "\n\n🎁 Награда: " + str(mail["reward"]) + " г\n📅 Дата: " + mail["date"]
				
				var claim_button = Button.new()
				claim_button.text = "ЗАБРАТЬ"
				claim_button.custom_minimum_size = Vector2(140, 38)
				claim_button.position = Vector2(325, 135) # Идеально ровно в самом низу
				var mail_index = i
				claim_button.pressed.connect(func():
					current_weight += mail["reward"]
					_spawn_floating_text(mail["reward"])
					player_mail_box.remove_at(mail_index)
					_update_ui()
				)
				mail_panel.add_child(claim_button)
				
		mail_panel.add_child(mail_text)

	
	
	# Выбираем стиль по умолчанию (золотой)
		var path_to_style = "res://mail_style.tres"
	
	# Проверяем текст письма, чтобы изменить цвет плашки
		if "ОБНОВЛЕНИЕ" in mail_text.text or "ТЕХ" in mail_text.text:
			path_to_style = "res://mail_style_blue.tres"
		elif "ДРУГ" in mail_text.text or "Сообщение от" in mail_text.text:
			path_to_style = "res://mail_style_green.tres"

		var custom_mail_style = load(path_to_style)
		if custom_mail_style:
			mail_panel.add_theme_stylebox_override("panel", custom_mail_style)
		mail_list.add_child(mail_panel)


# Функция генерации писем при повышении ранга (награды из ТЗ)
func _give_league_reward(league_name: String) -> void:
	if league_name == "[Дачник] 🧺":
		_send_mail("🏆 РАНГ АП: БРОНЗА", "Вы достигли лиги Бронза!\nДостижение: 'Свой огород'", 10000, false)
	elif league_name == "[Огородник] 🌾":
		_send_mail("🏆 РАНГ АП: СЕРЕБРО", "Вы достигли лиги Серебро!\nДостижение: 'Мастер селекции'", 100000, false)
	elif league_name == "[Фермер] 🚜":
		_send_mail("🏆 РАНГ АП: ЗОЛОТО", "Вы достигли лиги Золото!\nДостижение: 'Золотая бахча'", 1000000, false)
	elif league_name == "[Магнат] 💸":
		_send_mail("🏆 РАНГ АП: АЛМАЗ", "Вы достигли лиги Алмаз!\nДостижение: 'Арбузный воротила'", 10000000, false)
	elif league_name == "[Лорд] 👑":
		_send_mail("🏆 РАНГ АП: ЭЛИТА", "Вы достигли лиги Элита!\nДостижение: 'Высший сорт'", 200000000, false)
	elif league_name == "[Атлант] 🔱":
		_send_mail("🏆 РАНГ АП: ТИТАН", "Вы достигли лиги Титан!\nДостижение: 'Сила титана'", 2000000000, false)
	elif league_name == "[БОГ БАХЧИ] 🌋":
		_send_mail("👑 АБСОЛЮТНЫЙ РЕКОРД!", "Вы достигли легендарной лиги!\nДостижение: 'Создатель миров'\nОТКРЫТ МАКСИМАЛЬНЫЙ УРОВЕНЬ ГРЯДОК!", 0, false)

func _check_league() -> void:
	var old_prefix = current_prefix
	if max_weight >= 10000000000: current_prefix = "[БОГ БАХЧИ] 🌋"; prefix_color = "#FF4500"; current_boost = 10.0
	elif max_weight >= 1000000000: current_prefix = "[Атлант] 🔱"; prefix_color = "#FFFFFF"; current_boost = 8.0
	elif max_weight >= 100000000: current_prefix = "[Лорд] 👑"; prefix_color = "#9370DB"; current_boost = 5.0
	elif max_weight >= 50000000: current_prefix = "[Магнат] 💸"; prefix_color = "#00FFFF"; current_boost = 3.0
	elif max_weight >= 1000000: current_prefix = "[Фермер] 🚜"; prefix_color = "#FFD700"; current_boost = 2.0
	elif max_weight >= 100000: current_prefix = "[Огородник] 🌾"; prefix_color = "#C0C0C0"; current_boost = 1.5
	elif max_weight >= 1000: current_prefix = "[Дачник] 🧺"; prefix_color = "#8B4513"; current_boost = 1.2
	else: current_prefix = "[Росток] 🌱"; prefix_color = "#888888"; current_boost = 1.0

	if old_prefix != current_prefix and current_prefix != "[Росток] 🌱":
		_give_league_reward(current_prefix)
		_animate_league_up()

# --- 🚀 СИСТЕМА НАВИГАЦИИ (УПРАВЛЕНИЕ ВКЛАДКАМИ) ---
func _show_screen(target_screen: Control) -> void:
	clicker_screen.visible = false
	inventory_screen.visible = false
	clans_screen.visible = false
	friends_screen.visible = false
	profile_screen.visible = false
	market_screen.visible = false
	rating_screen.visible = false
	planta_screen.visible = false
	mail_screen.visible = false
	
	target_screen.visible = true
	social_panel.visible = false
	menu_panel.visible = false

func _on_to_inventory_button_pressed() -> void: _show_screen(inventory_screen)
func _on_to_clicker_button_pressed() -> void: _show_screen(clicker_screen)
func _on_to_social_button_pressed() -> void:
	social_panel.visible = !social_panel.visible
	menu_panel.visible = false
func _on_to_menu_button_pressed() -> void:
	menu_panel.visible = !menu_panel.visible
	social_panel.visible = false

func _on_clans_button_pressed() -> void: _show_screen(clans_screen)
func _on_friends_button_pressed() -> void: _show_screen(friends_screen)
func _on_profile_button_pressed() -> void: _show_screen(profile_screen)
func _on_planta_button_pressed() -> void: _show_screen(planta_screen)
func _on_market_button_pressed() -> void: _show_screen(market_screen)
func _on_rating_button_pressed() -> void: _show_screen(rating_screen)

# СИГНАЛ НАЖАТИЯ НА КНОПКУ ПОЧТЫ НА ГЛАВНОМ ЭКРАНЕ
func _on_mail_open_button_pressed() -> void:
	_show_screen(mail_screen)

# --- ✨ СОЧНЫЕ ВИЗУАЛЬНЫЕ ЭФФЕКТЫ ---
func _spawn_floating_text(amount: int) -> void:
	var dynamic_label = Label.new()
	dynamic_label.text = "+" + str(amount) + " г"
	var custom_color = Color(prefix_color)
	custom_color.a = 0.7 
	dynamic_label.modulate = custom_color
	dynamic_label.add_theme_constant_override("outline_size", 3)
	dynamic_label.add_theme_color_override("font_outline_color", Color.BLACK)
	dynamic_label.add_theme_font_size_override("font_size", 34)
	add_child(dynamic_label)
	var mouse_pos = get_local_mouse_position()
	dynamic_label.position = mouse_pos - Vector2(30, 20)
	var random_x = randf_range(-70.0, 70.0) 
	var random_y = randf_range(-130.0, -90.0) 
	var target_position = dynamic_label.position + Vector2(random_x, random_y)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(dynamic_label, "position", target_position, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(dynamic_label, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(dynamic_label.queue_free)

func _animate_click() -> void:
	var tween = create_tween()
	tween.tween_property(watermelon_button, "scale", Vector2(0.9, 0.9), 0.05)
	tween.tween_property(watermelon_button, "scale", Vector2(1.0, 1.0), 0.05)

func _animate_league_up() -> void:
	var tween = create_tween()
	tween.tween_property(league_label, "scale", Vector2(1.4, 1.4), 0.1)
	tween.tween_property(league_label, "scale", Vector2(1.0, 1.0), 0.2)

# Функция сохранения данных в файл
func _save_game_data() -> void:
	var config = ConfigFile.new()
	
	# Записываем состояние: прочитал ли игрок стартовое письмо
	config.set_value("PlayerMail", "has_read_update_v12", true)
	
	# Сохраняем файл на устройство (папка user:// безопасна для сохранений)
	config.save("user://savegame.cfg")

# Функция загрузки данных из файла
func _load_game_data() -> bool:
	var config = ConfigFile.new()
	var error = config.load("user://savegame.cfg")
	
	# Если файла еще нет (первый запуск) — возвращаем false
	if error != OK:
		return false
		
	# Читаем значение. Если его там нет, по умолчанию вернется false
	var has_read = config.get_value("PlayerMail", "has_read_update_v12", false)
	return has_read

func _on_upgrade_click_button_pressed() -> void:
	if current_weight >= click_price:
		current_weight -= click_price
		click_level += 1
		click_power += 1 # Сила клика увеличивается на 1 кг
		click_price = int(click_price * 1.5)
		_update_ui()
	else:
		print("Мало веса для прокачки клика!")

func _on_upgrade_auto_button_pressed() -> void:
	if current_tier_index >= tier_names.size():
		print("Вся плантация прокачана!")
		return
		
	# Пороги веса для открытия грядок по лигам из ТЗ
	var tier_league_requirements: Array = [
		0,             # Слоты №1-2  -> Новичок (0 г)
		100000,        # Слоты №3-5  -> Бронза (100к г)
		1000000,       # Слоты №6-10 -> Серебро (1М г)
		50000000,      # Слоты №11-20 -> Золото (50М г) - по ТЗ Авто-сбор
		500000000,     # Слоты №21-30 -> Алмаз (500М г)
		10000000000,   # Слоты №31-40 -> Элита (10Б г)
		100000000000,  # Слоты №41-45 -> Титан (100Б г)
		10000000000000, # Слоты №46-50 -> Легенда (10Т г)
		10000000000000  # UPGRADE MAX -> Легенда (10Т г)
	]
	
	# Проверяем, хватает ли общего веса для этой лиги
	# (Если у тебя общий накопленный вес за всё время считается в другой переменной, замени current_weight на неё)
	if current_weight < tier_league_requirements[current_tier_index]:
		print("Эта грядка заблокирована! Повысь уровень Лиги.")
		return
		
	var price = tier_prices[current_tier_index]
	if current_weight >= price:
		current_weight -= price
		owned_beds_per_tier[current_tier_index] += 1
		_update_ui()
	else:
		print("Не хватает веса для покупки!")


func _on_test_blue_button_pressed() -> void:
	# Текст содержит слово ОБНОВЛЕНИЕ, поэтому плашка станет синей!
	_send_mail("📢 ТЕХ. ОБНОВЛЕНИЕ", "Мы добавили новые крутые функции на плантацию!", 0, false)

func _on_test_green_button_pressed() -> void:
	# Текст содержит слово ДРУГ, поэтому плашка станет зелёной!
	_send_mail("👋 ТВОЙ ДРУГ", "Привет! Я оценил твой крутой дизайн кнопок, выглядит сочно!", 0, false)
