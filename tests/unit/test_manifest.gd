extends RefCounted

func run() -> Array:
	var failures := 0
	var logs: PackedStringArray = []

	# Test: manifest roundtrip preserves required fields.
	var manifest = preload("res://addons/scene_bundle/core/bundle/manifest.gd").new()
	var input_data := {
		"bundle_format_version": "1.0",
		"bundle_name": "pause_menu",
		"bundle_id": "scene_bundle.pause_menu.20260419_120001",
		"entry_scene": "res://ui/pause_menu.tscn",
		"files": []
	}
	var json_text = manifest.to_json(input_data)
	var parsed = manifest.from_json(json_text)
	if parsed.get("bundle_name", "") != "pause_menu":
		failures += 1
		logs.append("FAIL test_manifest_roundtrip_preserves_fields: bundle_name mismatch")

	# Test: unsupported version rejected.
	var bad_data := input_data.duplicate(true)
	bad_data["bundle_format_version"] = "9.9"
	var validation = manifest.validate(bad_data)
	if validation.get("ok", false):
		failures += 1
		logs.append("FAIL test_manifest_version_rejects_unsupported: expected invalid version")

	if logs.is_empty():
		logs.append("PASS test_manifest_roundtrip_preserves_fields")
		logs.append("PASS test_manifest_version_rejects_unsupported")
	return ["\n".join(logs), failures]
