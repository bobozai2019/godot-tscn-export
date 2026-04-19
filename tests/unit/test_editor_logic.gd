extends RefCounted

func run() -> Array:
	var failures := 0
	var logs: PackedStringArray = []
	var logic_path := "res://addons/scene_bundle/editor/editor_logic.gd"

	if not ResourceLoader.exists(logic_path):
		failures += 1
		logs.append("FAIL test_editor_logic_exists: missing %s" % logic_path)
		return ["\n".join(logs), failures]

	var logic = load(logic_path).new()

	var choose_ok: Dictionary = logic.choose_scene_for_export(PackedStringArray(["res://scenes/a.tscn"]))
	if not bool(choose_ok.get("ok", false)):
		failures += 1
		logs.append("FAIL test_choose_scene_for_export_accepts_single_tscn")

	var choose_many: Dictionary = logic.choose_scene_for_export(PackedStringArray([
		"res://scenes/a.tscn",
		"res://scenes/b.tscn",
	]))
	if bool(choose_many.get("ok", true)):
		failures += 1
		logs.append("FAIL test_choose_scene_for_export_rejects_multi_select")

	var choose_wrong: Dictionary = logic.choose_scene_for_export(PackedStringArray(["res://textures/a.png"]))
	if bool(choose_wrong.get("ok", true)):
		failures += 1
		logs.append("FAIL test_choose_scene_for_export_rejects_non_scene")

	var suggested: String = logic.suggest_bundle_filename("res://scenes/creature_visuals/test_subject.tscn")
	if suggested != "test_subject.bundle.zip":
		failures += 1
		logs.append("FAIL test_suggest_bundle_filename")

	if logs.is_empty():
		logs.append("PASS test_choose_scene_for_export_accepts_single_tscn")
		logs.append("PASS test_choose_scene_for_export_rejects_multi_select")
		logs.append("PASS test_choose_scene_for_export_rejects_non_scene")
		logs.append("PASS test_suggest_bundle_filename")
	return ["\n".join(logs), failures]
