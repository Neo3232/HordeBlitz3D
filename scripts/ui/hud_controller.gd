extends CanvasLayer
## Portrait 9:16 Mobile HUD:
## Top XP Bar + Level Badge, Survival Timer, Kill Counter, HP Bar, Boss HP Bar,
## Level-Up 3-Card Upgrade Picker, Game Over Panel, and Splash Screen.

@onready var xp_bar: ProgressBar = $TopHUD/XPBar
@onready var level_label: Label = $TopHUD/StatsRow/LevelLabel
@onready var timer_label: Label = $TopHUD/StatsRow/TimerLabel
@onready var kills_label: Label = $TopHUD/StatsRow/KillsLabel
@onready var hp_bar: ProgressBar = $TopHUD/HPBar
@onready var boss_panel: PanelContainer = $TopHUD/BossPanel
@onready var boss_name_label: Label = $TopHUD/BossPanel/VBox/BossName
@onready var boss_hp_bar: ProgressBar = $TopHUD/BossPanel/VBox/BossHPBar
@onready var joystick: Control = $VirtualJoystick

@onready var upgrade_panel: PanelContainer = $UpgradeModal
@onready var upgrade_cards_box: VBoxContainer = $UpgradeModal/VBox/CardsBox
@onready var splash_panel: ColorRect = $SplashScreen
@onready var game_over_panel: PanelContainer = $GameOverModal
@onready var game_over_stats: Label = $GameOverModal/VBox/StatsLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_panel.visible = false
	upgrade_panel.visible = false
	game_over_panel.visible = false
	splash_panel.visible = true

	GameManager.xp_changed.connect(_on_xp_changed)
	GameManager.health_changed.connect(_on_health_changed)
	GameManager.kills_changed.connect(_on_kills_changed)
	GameManager.level_up_triggered.connect(_on_level_up)
	GameManager.boss_spawned.connect(_on_boss_spawned)
	GameManager.boss_hp_changed.connect(_on_boss_hp_changed)
	GameManager.boss_defeated.connect(func(): boss_panel.visible = false)
	GameManager.game_over.connect(_on_game_over)

	# Load arcade font if downloaded
	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		var f: Font = load("res://assets/fonts/LilitaOne-Regular.ttf")
		level_label.add_theme_font_override("font", f)
		timer_label.add_theme_font_override("font", f)
		kills_label.add_theme_font_override("font", f)


func _process(_delta: float) -> void:
	if GameManager.is_running:
		timer_label.text = GameManager.format_time(GameManager.elapsed_time)


func _on_start_button_pressed() -> void:
	splash_panel.visible = false
	AudioManager.play_bgm()
	GameManager.start_run()


func _on_retry_button_pressed() -> void:
	get_tree().paused = false
	ObjectPooler.clear_all_pools()
	get_tree().reload_current_scene()


func _on_xp_changed(curr: float, req: float, lvl: int) -> void:
	xp_bar.max_value = req
	xp_bar.value = curr
	level_label.text = "LV %d" % lvl


func _on_health_changed(curr: float, mx: float) -> void:
	hp_bar.max_value = mx
	hp_bar.value = curr


func _on_kills_changed(total: int) -> void:
	kills_label.text = "KILLS: %d" % total


func _on_boss_spawned(bname: String, max_hp: float) -> void:
	boss_name_label.text = "BOSS: " + bname
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = max_hp
	boss_panel.visible = true


func _on_boss_hp_changed(curr: float, mx: float) -> void:
	boss_hp_bar.max_value = mx
	boss_hp_bar.value = curr


func _on_level_up(_new_level: int) -> void:
	for c in upgrade_cards_box.get_children():
		c.queue_free()

	var choices: Array = GameManager.upgrade_manager_ref.roll_choices(3)
	for upg in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 110)
		btn.text = "%s\n%s" % [upg["title"], upg["desc"]]
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(func():
			upgrade_panel.visible = false
			GameManager.upgrade_manager_ref.apply_upgrade(upg["id"])
		)
		upgrade_cards_box.add_child(btn)

	upgrade_panel.visible = true


func _on_game_over(survival_time: float, total_kills: int, level_reached: int) -> void:
	game_over_stats.text = "SURVIVED: %s\nKILLS: %d\nLEVEL REACHED: %d" % [
		GameManager.format_time(survival_time), total_kills, level_reached
	]
	game_over_panel.visible = true
