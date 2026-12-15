extends SceneTree

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const WARMUP_FRAMES := 8

var _frame_count: int = 0
var _output_path: String = "screenshots/preview.png"
var _done: bool = false


func _initialize() -> void:
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if user_args.size() > 0 and not user_args[0].is_empty():
		_output_path = user_args[0]

	var packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	if packed == null:
		push_error("Failed to load scene: %s" % MAIN_SCENE_PATH)
		quit(1)
		return

	var instance: Node = packed.instantiate()
	root.add_child(instance)


func _process(_delta: float) -> bool:
	if _done:
		return true

	_frame_count += 1
	if _frame_count < WARMUP_FRAMES:
		return false

	_done = true
	var abs_out: String = (
		_output_path
		if _output_path.is_absolute_path()
		else ProjectSettings.globalize_path("res://").path_join(_output_path)
	)

	var parent_dir: String = abs_out.get_base_dir()
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(parent_dir)
	if mk_err != OK:
		push_error("Failed to create screenshot dir %s (err=%d)" % [parent_dir, mk_err])
		quit(1)
		return true

	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("Captured viewport image is empty (run with Xvfb + opengl3 renderer)")
		quit(1)
		return true

	var save_err: Error = image.save_png(abs_out)
	if save_err != OK:
		push_error("Failed to save screenshot to %s (err=%d)" % [abs_out, save_err])
		quit(1)
		return true

	print("Saved screenshot: %s (%dx%d)" % [abs_out, image.get_width(), image.get_height()])
	quit(0)
	return true
