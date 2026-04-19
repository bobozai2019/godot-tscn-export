extends RefCounted

func run() -> Array:
	var failures := 0
	var logs: PackedStringArray = []

	var logger = load("res://addons/scene_bundle/editor/import_report_logger.gd").new()
	var result := {
		"ok": true,
		"entry_scene": "res://scenes/a.tscn",
		"written": 10,
		"identical": 3,
		"skipped_conflicts": PackedStringArray(["res://foo/bar.tres"]),
		"overwritten_conflicts": PackedStringArray()
	}
	var report: Dictionary = logger.build_report("D:/tmp/a.zip", result)
	if not bool(report.get("ok", false)):
		failures += 1
		logs.append("FAIL test_build_report_ok")
	if PackedStringArray(report.get("skipped_conflicts", PackedStringArray())).size() != 1:
		failures += 1
		logs.append("FAIL test_build_report_conflict_count")

	var write_result: Dictionary = logger.write_report(report)
	if not bool(write_result.get("ok", false)):
		failures += 1
		logs.append("FAIL test_write_report_ok")
	else:
		var log_path := String(write_result.get("path", ""))
		if not FileAccess.file_exists(log_path):
			failures += 1
			logs.append("FAIL test_write_report_file_exists")

	if logs.is_empty():
		logs.append("PASS test_build_report_ok")
		logs.append("PASS test_build_report_conflict_count")
		logs.append("PASS test_write_report_ok")
	return ["\n".join(logs), failures]
