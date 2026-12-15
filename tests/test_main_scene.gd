extends GutTest

const MAIN_SCENE := preload("res://scenes/main.tscn")


func test_input_actions_are_registered() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "dash", "reset_game"]:
		assert_true(InputMap.has_action(action), "Missing input action: %s" % action)


func test_main_scene_initializes_player_and_stars() -> void:
	var main := MAIN_SCENE.instantiate() as MainGame
	add_child_autofree(main)

	assert_not_null(main.player)
	assert_eq(main.get_active_star_count(), MainGame.STAR_COUNT)
	assert_eq(main.state.score, 0)
	assert_eq(main.score_label.text, "SCORE  0")


func test_collecting_star_updates_score_hud_and_signal() -> void:
	var main := MAIN_SCENE.instantiate() as MainGame
	add_child_autofree(main)
	watch_signals(main)

	var star := main.star_container.get_child(0) as StarPickup
	var gained: int = main.collect_star(star)

	assert_gt(gained, 0)
	assert_eq(main.state.score, gained)
	assert_eq(main.score_label.text, "SCORE  %d" % gained)
	assert_signal_emitted_with_parameters(main, "score_changed", [gained])
	assert_eq(main.get_active_star_count(), MainGame.STAR_COUNT)


func test_player_dash_respects_cooldown() -> void:
	var main := MAIN_SCENE.instantiate() as MainGame
	add_child_autofree(main)

	assert_true(main.player.trigger_dash(Vector2.RIGHT))
	assert_gt(main.player.velocity.x, Player.MOVE_SPEED)
	assert_false(main.player.trigger_dash(Vector2.RIGHT), "Dash should respect cooldown")


func test_reset_round_preserves_best_score() -> void:
	var main := MAIN_SCENE.instantiate() as MainGame
	add_child_autofree(main)

	var star := main.star_container.get_child(0) as StarPickup
	main.collect_star(star)
	var prev_best: int = main.state.best_score

	main.reset_round()

	assert_eq(main.state.score, 0)
	assert_eq(main.state.best_score, prev_best)
	assert_eq(main.best_label.text, "BEST  %d" % prev_best)
