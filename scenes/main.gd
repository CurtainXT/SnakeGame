extends Control
## 顶层控制器：状态机（菜单 / 游戏中 / 暂停 / 结束）+ 全局输入 + 界面切换 + 音频。
## 游戏规则不在这里：见 scripts/snake_logic.gd（纯逻辑）与 scenes/game/game.gd（节拍与表现）。

enum State { MENU, PLAYING, PAUSED, GAME_OVER }

const GameScene := preload("res://scenes/game/game.tscn")

@onready var _game_holder: Control = $GameHolder
# 下面这些节点各自挂了脚本（信号/方法在脚本里），故意不加类型注解，避免静态检查看不到脚本成员
@onready var _main_menu = $UI/MainMenu
@onready var _hud = $UI/HUD
@onready var _pause_menu = $UI/PauseMenu
@onready var _game_over = $UI/GameOver
@onready var _flash = $UI/FlashOverlay

var state: State = State.MENU
var _game = null
var _started := false


func _ready() -> void:
	_main_menu.play_pressed.connect(_on_play_pressed)
	_main_menu.quit_pressed.connect(_on_quit_pressed)
	_pause_menu.resume_pressed.connect(_on_resume_pressed)
	_pause_menu.restart_pressed.connect(_on_restart_pressed)
	_pause_menu.menu_pressed.connect(_on_back_to_menu)
	_game_over.restart_pressed.connect(_on_restart_pressed)
	_game_over.menu_pressed.connect(_on_back_to_menu)
	GameState.mute_changed.connect(_on_mute_changed)
	_hud.set_muted(GameState.muted)
	go_to_menu()


# ---------------------------------------------------------------- 全局输入

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.is_echo():
			return
		if event.pressed and event.keycode == KEY_M:
			AudioManager.toggle_mute()
			_hud.set_muted(GameState.muted)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("pause_game"):
		get_viewport().set_input_as_handled()
		if state == State.PLAYING:
			pause_game()
		elif state == State.PAUSED:
			resume_game()
		return

	var dir := Vector2i.ZERO
	if event.is_action_pressed("move_up"):
		dir = Vector2i.UP
	elif event.is_action_pressed("move_down"):
		dir = Vector2i.DOWN
	elif event.is_action_pressed("move_left"):
		dir = Vector2i.LEFT
	elif event.is_action_pressed("move_right"):
		dir = Vector2i.RIGHT

	if dir != Vector2i.ZERO:
		if state == State.PLAYING and _game != null:
			_game.request_direction(dir)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# 切出窗口自动暂停，避免回来时已经撞墙
	if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING:
		pause_game()


# ---------------------------------------------------------------- 状态切换

func go_to_menu() -> void:
	_started = false
	_clear_game()
	state = State.MENU
	_refresh_panels()
	_main_menu.refresh_high_score()
	_main_menu.focus_play()
	AudioManager.play_bgm()


func start_game() -> void:
	_started = true
	_clear_game()
	_game = GameScene.instantiate()
	_game.name = "Game"
	_game_holder.add_child(_game)
	_game.score_changed.connect(_on_score_changed)
	_game.food_eaten.connect(_on_food_eaten)
	_game.died.connect(_on_game_died)
	_game.won.connect(_on_game_won)
	GameState.last_score = 0
	_hud.reset()
	_game.start_round()
	state = State.PLAYING
	_refresh_panels()
	AudioManager.play_bgm()


func pause_game() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	if _game != null:
		_game.stop_round()
	_refresh_panels()
	_pause_menu.focus_resume()
	AudioManager.duck_bgm(true)


func resume_game() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	_refresh_panels()
	if _game != null:
		_game.resume_round()
	AudioManager.play_bgm()


func quit_game() -> void:
	get_tree().quit()


# ---------------------------------------------------------------- 游戏回调

func _on_play_pressed() -> void:
	AudioManager.play_sfx("start")
	start_game()


func _on_score_changed(score: int, level: int) -> void:
	GameState.last_score = score
	_hud.set_score(score, level)


func _on_food_eaten(_cell: Vector2i, _score: int) -> void:
	AudioManager.play_sfx("eat")


func _on_game_died(final_score: int) -> void:
	AudioManager.play_sfx("die")
	_flash.play(0.55, 0.55, Color(0.92, 0.18, 0.24))
	var is_record := GameState.submit_score(final_score)
	AudioManager.duck_bgm(true)
	state = State.GAME_OVER
	_refresh_panels()
	_game_over.show_result(final_score, GameState.high_score, is_record, false)


func _on_game_won(final_score: int) -> void:
	AudioManager.play_sfx("start")
	_flash.play(0.7, 0.4, Color(0.25, 0.95, 0.55))
	var is_record := GameState.submit_score(final_score)
	AudioManager.duck_bgm(true)
	state = State.GAME_OVER
	_refresh_panels()
	_game_over.show_result(final_score, GameState.high_score, is_record, true)


func _on_resume_pressed() -> void:
	resume_game()


func _on_restart_pressed() -> void:
	start_game()


func _on_back_to_menu() -> void:
	AudioManager.play_sfx("click")
	go_to_menu()


func _on_quit_pressed() -> void:
	quit_game()


func _on_mute_changed(muted: bool) -> void:
	_hud.set_muted(muted)


# ---------------------------------------------------------------- 内部

func _clear_game() -> void:
	if _game != null and is_instance_valid(_game):
		# 先摘出树：否则 queue_free() 的延迟期里同名节点仍在，新实例会被自动改名为 "@Node2D@2"
		if _game.get_parent() != null:
			_game.get_parent().remove_child(_game)
		_game.queue_free()
	_game = null


## 面板可见性完全由 state 推导，避免各处手写 visible 造成状态不一致
func _refresh_panels() -> void:
	var in_play := _started and (state == State.PLAYING or state == State.PAUSED)
	_game_holder.visible = _started
	_hud.visible = in_play
	_main_menu.visible = state == State.MENU
	_pause_menu.visible = state == State.PAUSED
	_game_over.visible = state == State.GAME_OVER
