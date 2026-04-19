extends SceneTree

# Harness skeleton for export-import smoke tests.
# Full pipeline steps will be implemented in later phases.
func _initialize() -> void:
	var report := {
		"bundle_id": "",
		"status": "not_implemented",
		"steps": [
			"export",
			"import",
			"load_entry_scene",
			"instantiate_entry_scene"
		],
		"warnings": ["harness skeleton only"]
	}
	var json_text := JSON.stringify(report, "\t")
	print(json_text)
	quit(0)
