extends RefCounted

func run() -> Array:
	var failures := 0
	var logs: PackedStringArray = []
	var script_path := "res://addons/scene_bundle/editor/context_callback_util.gd"
	if not ResourceLoader.exists(script_path):
		failures += 1
		logs.append("FAIL test_context_callback_util_exists: missing %s" % script_path)
		return ["\n".join(logs), failures]

	var util_script = load(script_path)
	var path_from_two: String = util_script.extract_scene_path("ignored_by_engine", "res://scenes/a.tscn")
	if path_from_two != "res://scenes/a.tscn":
		failures += 1
		logs.append("FAIL test_extract_scene_path_prefers_second_argument")

	var path_from_one: String = util_script.extract_scene_path("res://scenes/b.tscn", null)
	if path_from_one != "res://scenes/b.tscn":
		failures += 1
		logs.append("FAIL test_extract_scene_path_supports_single_argument")

	if logs.is_empty():
		logs.append("PASS test_extract_scene_path_prefers_second_argument")
		logs.append("PASS test_extract_scene_path_supports_single_argument")
	return ["\n".join(logs), failures]
