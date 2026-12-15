class_name MainGame
extends Node2D

signal score_changed(new_score: int)

const STAR_COUNT := 3
const COLLECT_DISTANCE := 38.0
const COMBO_WINDOW_SEC := 2.4

var state: GameState = GameState.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _combo_streak: int = 0
var _combo_timer: float = 0.0
var _bursts: Array[Dictionary] = []

@onready var player: Player = $Player
@onready var star_container: Node2D = $StarContainer
@onready var score_label: Label = $HUD/TopBar/ScoreLabel
@onready var best_label: Label = $HUD/TopBar/BestLabel
@onready var combo_label: Label = $HUD/TopBar/ComboLabel


func _ready() -> void:
	_rng.randomize()
	player.dashed.connect(_on_player_dashed)
	reset_round()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_game"):
		reset_round()
	elif event is InputEventMouseButton:
		var mouse_btn := event as InputEventMouseButton
		if mouse_btn.button_index == MOUSE_BUTTON_LEFT:
			player.set_pointer_target(mouse_btn.position, mouse_btn.pressed)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_motion := event as InputEventMouseMotion
		player.set_pointer_target(mouse_motion.position, true)


func _process(delta: float) -> void:
	player.position = state.clamp_position(player.position, Player.RADIUS + 4.0)

	if _combo_timer > 0.0:
		_combo_timer = maxf(_combo_timer - delta, 0.0)
		if _combo_timer == 0.0:
			_combo_streak = 0
			_refresh_hud()

	_check_star_collections()
	_update_bursts(delta)
	queue_redraw()


func reset_round() -> void:
	state.reset()
	_combo_streak = 0
	_combo_timer = 0.0
	_bursts.clear()
	player.reset_state(state.arena_rect.get_center())

	for child in star_container.get_children():
		child.queue_free()

	for _i in range(STAR_COUNT):
		spawn_star()

	_refresh_hud()
	score_changed.emit(state.score)


func spawn_star() -> StarPickup:
	var star := StarPickup.new()
	star.position = state.pick_spawn_position(player.position, 150.0, 48.0, _rng)
	star_container.add_child(star)
	return star


func collect_star(star: StarPickup) -> int:
	_combo_streak += 1
	_combo_timer = COMBO_WINDOW_SEC
	var gained: int = state.record_star_collected(_combo_streak)
	_spawn_burst(star.position, Color(0.99, 0.80, 0.22, 0.9))
	star.position = state.pick_spawn_position(player.position, 150.0, 48.0, _rng)
	_refresh_hud()
	score_changed.emit(state.score)
	return gained


func get_active_star_count() -> int:
	return star_container.get_child_count()


func _check_star_collections() -> void:
	for child in star_container.get_children():
		if child is StarPickup:
			var star := child as StarPickup
			if player.position.distance_to(star.position) <= COLLECT_DISTANCE:
				collect_star(star)


func _on_player_dashed(origin: Vector2) -> void:
	_spawn_burst(origin, Color(0.35, 0.82, 1.0, 0.8))


func _spawn_burst(origin: Vector2, color: Color) -> void:
	_bursts.append({"pos": origin, "radius": 14.0, "alpha": 0.9, "color": color})


func _update_bursts(delta: float) -> void:
	for i in range(_bursts.size() - 1, -1, -1):
		_bursts[i]["radius"] += 170.0 * delta
		_bursts[i]["alpha"] -= 2.4 * delta
		if _bursts[i]["alpha"] <= 0.0:
			_bursts.remove_at(i)


func _refresh_hud() -> void:
	score_label.text = "SCORE  %d" % state.score
	best_label.text = "BEST  %d" % state.best_score
	combo_label.text = (
		"COMBO  x%d" % _combo_streak if _combo_streak > 1 else "STARS  %d" % state.stars_collected
	)


func _draw() -> void:
	var rect: Rect2 = state.arena_rect
	draw_rect(rect, Color(0.08, 0.12, 0.22, 1.0), true)

	var grid_color := Color(0.16, 0.24, 0.38, 0.55)
	var step := 64.0
	var x: float = rect.position.x + step
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), grid_color, 1.0)
		x += step

	var y: float = rect.position.y + step
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), grid_color, 1.0)
		y += step

	draw_rect(rect, Color(0.22, 0.74, 0.97, 0.65), false, 2.5)

	for burst in _bursts:
		var c: Color = burst["color"]
		c.a = maxf(burst["alpha"], 0.0)
		draw_arc(burst["pos"], burst["radius"], 0.0, TAU, 32, c, 2.5, true)
