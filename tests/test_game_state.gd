extends GutTest


func test_initial_state_is_zeroed() -> void:
	var state := GameState.new()
	assert_eq(state.score, 0)
	assert_eq(state.stars_collected, 0)
	assert_eq(state.best_score, 0)


func test_record_star_collected_applies_combo_and_tracks_best() -> void:
	var state := GameState.new()
	var first_gain: int = state.record_star_collected(1)
	var second_gain: int = state.record_star_collected(2)

	assert_eq(first_gain, GameState.BASE_STAR_POINTS)
	assert_eq(second_gain, GameState.BASE_STAR_POINTS + GameState.COMBO_BONUS_STEP)
	assert_eq(state.stars_collected, 2)
	assert_eq(state.score, first_gain + second_gain)
	assert_eq(state.best_score, state.score)


func test_reset_clears_round_but_preserves_best_score() -> void:
	var state := GameState.new()
	state.record_star_collected(1)
	state.record_star_collected(2)
	var expected_best: int = state.best_score

	state.reset()

	assert_eq(state.score, 0)
	assert_eq(state.stars_collected, 0)
	assert_eq(state.best_score, expected_best)


func test_clamp_position_keeps_point_inside_arena() -> void:
	var rect := Rect2(Vector2(100.0, 50.0), Vector2(400.0, 300.0))
	var state := GameState.new(rect)

	var top_left: Vector2 = state.clamp_position(Vector2(-50.0, -20.0), 20.0)
	var bottom_right: Vector2 = state.clamp_position(Vector2(999.0, 999.0), 20.0)

	assert_eq(top_left, Vector2(120.0, 70.0))
	assert_eq(bottom_right, Vector2(480.0, 330.0))


func test_pick_spawn_position_stays_inside_arena_and_away_from_player() -> void:
	var state := GameState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var avoid := state.arena_rect.get_center()

	for _i in range(10):
		var pos: Vector2 = state.pick_spawn_position(avoid, 140.0, 44.0, rng)
		assert_true(state.arena_rect.has_point(pos), "Spawn position should lie inside arena")
		assert_gte(pos.distance_to(avoid), 140.0, "Spawn should respect minimum distance")
