class_name GameState
extends RefCounted

const DEFAULT_ARENA_RECT := Rect2(Vector2(80.0, 96.0), Vector2(1120.0, 544.0))
const BASE_STAR_POINTS := 10
const COMBO_BONUS_STEP := 5

var score: int = 0
var stars_collected: int = 0
var best_score: int = 0
var arena_rect: Rect2 = DEFAULT_ARENA_RECT


func _init(p_arena_rect: Rect2 = DEFAULT_ARENA_RECT) -> void:
	arena_rect = p_arena_rect


func record_star_collected(streak: int = 1) -> int:
	var clamped_streak: int = maxi(streak, 1)
	var gained: int = BASE_STAR_POINTS + (clamped_streak - 1) * COMBO_BONUS_STEP
	stars_collected += 1
	score += gained
	if score > best_score:
		best_score = score
	return gained


func reset() -> void:
	score = 0
	stars_collected = 0


func clamp_position(pos: Vector2, margin: float = 24.0) -> Vector2:
	var min_x: float = arena_rect.position.x + margin
	var max_x: float = arena_rect.position.x + arena_rect.size.x - margin
	var min_y: float = arena_rect.position.y + margin
	var max_y: float = arena_rect.position.y + arena_rect.size.y - margin
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))


func pick_spawn_position(
	avoid_pos: Vector2,
	min_distance: float = 140.0,
	margin: float = 44.0,
	rng: RandomNumberGenerator = null
) -> Vector2:
	var generator: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()

	var min_x: float = arena_rect.position.x + margin
	var max_x: float = arena_rect.position.x + arena_rect.size.x - margin
	var min_y: float = arena_rect.position.y + margin
	var max_y: float = arena_rect.position.y + arena_rect.size.y - margin

	var candidate := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
	for _attempt in range(16):
		candidate = Vector2(
			generator.randf_range(min_x, max_x), generator.randf_range(min_y, max_y)
		)
		if candidate.distance_to(avoid_pos) >= min_distance:
			return candidate
	return candidate
