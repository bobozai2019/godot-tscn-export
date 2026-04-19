extends RefCounted

func run() -> Array:
	var failures := 0
	var logs: PackedStringArray = []

	var path_util = preload("res://addons/scene_bundle/core/util/path_util.gd").new()

	var mapped = path_util.to_bundle_path("res://ui/pause_menu.tscn")
	if mapped != "files/ui/pause_menu.tscn":
		failures += 1
		logs.append("FAIL test_path_mapping_preserves_relative_structure: expected files/ui/pause_menu.tscn")

	var restored = path_util.to_res_path(mapped)
	if restored != "res://ui/pause_menu.tscn":
		failures += 1
		logs.append("FAIL test_path_reverse_mapping: expected res://ui/pause_menu.tscn")

	if logs.is_empty():
		logs.append("PASS test_path_mapping_preserves_relative_structure")
		logs.append("PASS test_path_reverse_mapping")
	return ["\n".join(logs), failures]
