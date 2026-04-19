extends SceneTree

var failed := 0

func _initialize() -> void:
	var tests = [
		"res://tests/unit/test_manifest.gd",
		"res://tests/unit/test_path_util.gd",
		"res://tests/unit/test_editor_logic.gd",
		"res://tests/unit/test_fs_context_menu_plugin.gd",
		"res://tests/unit/test_import_report_logger.gd"
	]
	for test_path in tests:
		_run_test_file(test_path)
	if failed > 0:
		print("TEST RESULT: FAIL (", failed, " failed)")
		quit(1)
	else:
		print("TEST RESULT: PASS")
		quit(0)

func _run_test_file(test_path: String) -> void:
	if not ResourceLoader.exists(test_path):
		failed += 1
		push_error("Test file does not exist: %s" % test_path)
		return
	var script := load(test_path)
	if script == null or not (script is GDScript):
		failed += 1
		push_error("FAILED to load test file: %s" % test_path)
		return
	if not script.can_instantiate():
		failed += 1
		push_error("Test file cannot instantiate (likely parse error): %s" % test_path)
		return
	var obj: Object = script.new()
	if obj == null:
		failed += 1
		push_error("Failed to instantiate test script: %s" % test_path)
		return
	if not obj.has_method("run"):
		failed += 1
		push_error("Test file missing run(): %s" % test_path)
		return
	var result = obj.run()
	if result is Array and result.size() == 2:
		failed += int(result[1])
		print(result[0])
		return
	failed += 1
	push_error("Invalid test result shape: %s" % test_path)
