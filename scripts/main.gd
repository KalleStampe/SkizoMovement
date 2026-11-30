extends Node2D
@onready var score_label: Label = $HUD/ScorePanel/ScoreLabel
@onready var fade: ColorRect = $HUD/Fade
@onready var mana_label: Label = $HUD/Control/Sprite2D/ManaLabel
@onready var hud: CanvasLayer = $HUD
@onready var timer_display: Label = $HUD/TimerDisplay
@onready var timer: Timer = $HUD/Timer
@onready var total_time_seconds : int = 0


#signal level_complete_time(minutes:int, seconds:int)

var level: int = 1

const final_level = 3
var score: int = 0
var current_level_root: Node = null
var minutes = 0
var seconds = 0
var best_times: Dictionary = {}
var level_mana = {"1": 75, "2":25, "3": 25}
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#setup level
	fade.modulate.a = 1.0
	
	current_level_root = get_node("LevelRoot")
	await _load_level(level, true, false, true, true)
	timer.start()


#------------
#LEVEL MNGMNT
#-----------------
func _load_level(level_number: int, first_load: bool, reset_score: bool, reset_mana: bool, reset_timer: bool) -> void:
	#fade out 
	if not first_load:
		await _fade(1.0)
	if reset_score:
		score = 0
		score_label.text = "Score: 0"
	if reset_timer:
		total_time_seconds = 0
		timer_display.text = "0:00"
	if reset_mana:
		mana_label.text = "0"
		Globals.mana = level_mana[str(level)]
	if current_level_root:
		current_level_root.queue_free()
		
		#ændrer level
		var level_path = "res://scenes/levels/level%s.tscn" % level_number
		current_level_root = load(level_path).instantiate()
		add_child(current_level_root) 
		current_level_root.name = "LevelRoot"
		_setup_level(current_level_root)
		#CONNECT PLAYER
		var player = current_level_root.find_child("Player", true, false)
		
		if player:
			player.player_died.connect(_on_player_died)
		else:
			print("playernotfound")
		#fade in
		await _fade(0.0)
func _setup_level(level_root: Node) -> void:
	var Killzone = level_root.get_node_or_null("Killzone")
	if Killzone:
		Killzone.player_died.connect(_on_player_died)
#connect exit
	var exit_area = level_root.get_node_or_null("flag/Exit")
	exit_area.body_entered.connect(_on_exit_body_entered)
	
#connect enemies
	var enemies = level_root.get_node_or_null("Enemies")
	if enemies:
		for enemy in enemies.get_children():
			enemy.player_died.connect(_on_player_died)
#connect apple
	var apples = level_root.get_node_or_null("Apples")
	if apples:
		for apple in apples.get_children():
			apple.collected.connect(increase_score)
#---
#signal handlers
#---
func _on_player_died(body):
	await body.die()
	_load_level(level, false, true, true, true)
		
func _on_exit_body_entered(body: Node2D) -> void:
	if body.name != "Player":
		return
	body.can_move = false
	hud.hide()
	timer.stop()
	#level_complete_time.emit(minutes, seconds)
	var highscore_screen = load("res://scenes/highscores/highscore%s.tscn" % level).instantiate()
	add_child(highscore_screen)
	
	#pb
	var is_pb: bool = not best_times.has(level) or total_time_seconds < best_times[level]
	if is_pb:
		best_times[level] = total_time_seconds
	
	
	var best: int = best_times[level]
	highscore_screen.get_node("%level_time").text = "Time: %d:%02d" % [total_time_seconds / 60, total_time_seconds % 60]
	highscore_screen.get_node("%BestTime").text = "Best Time: %d:%02d" % [best / 60, best % 60]
	
	highscore_screen.get_node ("%ContinueButton").continue_requested.connect(func():
		highscore_screen.queue_free()
		hud.show()
		next_level(false), CONNECT_ONE_SHOT)
		
	highscore_screen.get_node ("%RetryButton").retry_requested.connect(func():
		highscore_screen.queue_free()
		hud.show()
		next_level(true), CONNECT_ONE_SHOT)
	
func next_level(retry: bool):
		if retry:
			await _load_level(level, false, false, true, true)
			timer.start()
		elif level < final_level:
			level +=1
			await _load_level(level, false, false, true, true)
			timer.start()
		else:
			game_win()

func game_win() -> void:
	get_tree().change_scene_to_file("res://scenes/gamewin.tscn")

func increase_score() -> void:
	score += 1
	score_label.text = "Score: %s" % score
	


func _on_timer_timeout() -> void:
	
	total_time_seconds += 1
	minutes = int(total_time_seconds / 60)
	seconds = total_time_seconds - minutes * 60
	
	timer_display.text = "%d:%02d"% [minutes, seconds]
	
	
func _process(delta: float) -> void:
	mana_label.text = "%d" % Globals.mana
	#------------
	#fade
	#------------
func _fade(to_alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a",to_alpha, 0.15)
	await tween.finished
