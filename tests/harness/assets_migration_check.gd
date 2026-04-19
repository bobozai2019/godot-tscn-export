extends SceneTree

const SCAN_ROOTS: Array[String] = [
	"res://scenes",
	"res://scripts",
	"res://animations",
	"res://images",
	"res://assets",
]

const TEXT_EXTENSIONS: Array[String] = [
	"tscn",
	"tres",
	"gd",
	"import",
]

const REGULAR_IMPORT_EXTENSIONS: Array[String] = [
	"png",
	"jpg",
	"jpeg",
	"webp",
	"bmp",
	"tga",
	"exr",
	"hdr",
	"svg",
	"ttf",
	"otf",
	"ogg",
	"wav",
	"mp3",
	"flac",
	"obj",
	"glb",
	"gltf",
	"mesh",
	"material",
]

const SCENE_CONTRACTS: Dictionary = {
	"res://scenes/creature_visuals/test_regent.tscn": {
		"nodes": ["SpineSprite"],
		"properties": {
			"SpineSprite": ["skeleton_data_res"],
		},
	},
	"res://scenes/creature_visuals/regent_min_display.tscn": {
		"nodes": ["Visuals"],
		"properties": {
			"Visuals": ["skeleton_data_res"],
		},
	},
	"res://scenes/combat/combat_mvp.tscn": {
		"nodes": [
			"OverlayMargin",
			"OverlayMargin/OverlayVBox",
			"OverlayMargin/OverlayVBox/BattleArea",
			"OverlayMargin/OverlayVBox/HandContainer",
			"RewardOverlay/RewardMargin/RewardCenter/RewardPanel",
		],
		"properties": {},
	},
	"res://scenes/cards/card_mvp.tscn": {
		"nodes": [
			"CardFrame",
			"CardFrame/Portrait",
			"CardFrame/PortraitBorder",
			"CardFrame/CostBadge/CostLabel",
			"CardFrame/NameLabel",
			"CardFrame/StatsLabel",
		],
		"properties": {},
	},
}

var _failures: Array[String] = []
var _checked_files: int = 0
var _checked_references: int = 0
var _checked_imports: int = 0
var _checked_scenes: int = 0


func _initialize() -> void:
	_check_project_asset_migration()
	if _failures.is_empty():
		print("[ASSETS_MIGRATION_PASS] files=%d references=%d imports=%d scenes=%d" % [
			_checked_files,
			_checked_references,
			_checked_imports,
			_checked_scenes,
		])
		quit(0)
	else:
		for failure in _failures:
			push_error("[ASSETS_MIGRATION_FAIL] %s" % failure)
		quit(1)


func _check_project_asset_migration() -> void:
	var files := _collect_files(SCAN_ROOTS)
	for path in files:
		_checked_files += 1
		if _is_text_resource(path):
			_check_text_resource_references(path)
		if path.ends_with(".import"):
			_check_import_file(path)
		else:
			_check_existing_sidecar_import(path)
		if path.get_extension().to_lower() in REGULAR_IMPORT_EXTENSIONS:
			_check_regular_imported_asset(path)
		if path.ends_with(".atlas"):
			_check_spine_atlas_pages(path)
		if path.ends_with("_skel_data.tres"):
			_check_spine_skeleton_data(path)

	_check_scene_contracts()


func _collect_files(roots: Array[String]) -> Array[String]:
	var collected: Array[String] = []
	for root in roots:
		_collect_files_recursive(root, collected)
	return collected


func _collect_files_recursive(path: String, collected: Array[String]) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name == "":
			break
		if name.begins_with("."):
			continue
		var child := path.path_join(name)
		if dir.current_is_dir():
			_collect_files_recursive(child, collected)
		else:
			collected.append(child)
	dir.list_dir_end()


func _is_text_resource(path: String) -> bool:
	return path.get_extension().to_lower() in TEXT_EXTENSIONS


func _check_text_resource_references(path: String) -> void:
	var text := _read_text(path)
	if text.is_empty():
		return
	for reference in _extract_res_paths(text):
		_checked_references += 1
		if not _resource_file_exists(reference):
			_fail("missing_reference source=%s target=%s" % [path, reference])


func _check_import_file(path: String) -> void:
	_checked_imports += 1
	var text := _read_text(path)
	if text.is_empty():
		return
	var import_paths := _extract_res_paths(text)
	for referenced_path in import_paths:
		if not _resource_file_exists(referenced_path):
			_fail("broken_import_reference source=%s target=%s" % [path, referenced_path])


func _check_regular_imported_asset(path: String) -> void:
	var import_path := "%s.import" % path
	if not FileAccess.file_exists(import_path):
		_fail("missing_import_file asset=%s import=%s" % [path, import_path])
		return
	var import_text := _read_text(import_path)
	for imported_file in _extract_imported_files(import_text):
		if not _resource_file_exists(imported_file):
			_fail("missing_import_artifact asset=%s artifact=%s" % [path, imported_file])


func _check_existing_sidecar_import(path: String) -> void:
	var sidecar_import := "%s.import" % path
	if not FileAccess.file_exists(sidecar_import):
		return
	var import_text := _read_text(sidecar_import)
	for imported_file in _extract_imported_files(import_text):
		if not _resource_file_exists(imported_file):
			_fail("missing_sidecar_import_artifact asset=%s artifact=%s" % [path, imported_file])


func _check_spine_atlas_pages(path: String) -> void:
	var atlas_text := _read_text(path)
	if atlas_text.is_empty():
		return
	for page in _extract_spine_atlas_pages(atlas_text):
		var page_path := path.get_base_dir().path_join(page)
		if not FileAccess.file_exists(page_path):
			_fail("missing_spine_atlas_page atlas=%s page=%s" % [path, page_path])


func _check_spine_skeleton_data(path: String) -> void:
	var text := _read_text(path)
	if text.is_empty():
		return
	var references := _extract_res_paths(text)
	for referenced_path in references:
		if referenced_path.ends_with(".atlas") or referenced_path.ends_with(".skel"):
			var import_path := "%s.import" % referenced_path
			if not FileAccess.file_exists(import_path):
				_fail("missing_spine_import source=%s import=%s" % [path, import_path])
				continue
			var import_text := _read_text(import_path)
			for imported_file in _extract_imported_files(import_text):
				if not _resource_file_exists(imported_file):
					_fail("missing_spine_import_artifact source=%s artifact=%s" % [path, imported_file])


func _check_scene_contracts() -> void:
	for scene_path in SCENE_CONTRACTS.keys():
		_checked_scenes += 1
		if not FileAccess.file_exists(scene_path):
			_fail("missing_scene_contract scene=%s" % scene_path)
			continue
		var scene_resource := load(scene_path)
		if scene_resource == null:
			_fail("scene_load_failed scene=%s" % scene_path)
			continue
		var instance: Node = scene_resource.instantiate()
		if instance == null:
			_fail("scene_instantiate_failed scene=%s" % scene_path)
			continue
		var contract: Dictionary = SCENE_CONTRACTS[scene_path]
		for node_path in contract.get("nodes", []):
			var node := instance.get_node_or_null(NodePath(node_path))
			if node == null:
				_fail("missing_contract_node scene=%s node=%s" % [scene_path, node_path])
		var property_contracts: Dictionary = contract.get("properties", {})
		for node_path in property_contracts.keys():
			var node := instance.get_node_or_null(NodePath(node_path))
			if node == null:
				continue
			for property_name in property_contracts[node_path]:
				if node.get(property_name) == null:
					_fail("missing_contract_property scene=%s node=%s property=%s" % [scene_path, node_path, property_name])
		instance.free()


func _extract_res_paths(text: String) -> Array[String]:
	var paths: Array[String] = []
	var regex := RegEx.new()
	regex.compile("res://[^\"'\\]\\),\\s]+")
	for result in regex.search_all(text):
		var path := result.get_string()
		if not paths.has(path):
			paths.append(path)
	return paths


func _extract_imported_files(import_text: String) -> Array[String]:
	var files: Array[String] = []
	for path in _extract_res_paths(import_text):
		if path.begins_with("res://.godot/imported/"):
			files.append(path)
	return files


func _extract_spine_atlas_pages(atlas_text: String) -> Array[String]:
	var pages: Array[String] = []
	var expect_page := true
	for raw_line in atlas_text.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty():
			expect_page = true
			continue
		if line.contains(":"):
			continue
		if expect_page and _looks_like_texture_page(line):
			pages.append(line)
			expect_page = false
	return pages


func _looks_like_texture_page(line: String) -> bool:
	var extension := line.get_extension().to_lower()
	return extension in ["png", "jpg", "jpeg", "webp"]


func _resource_file_exists(path: String) -> bool:
	if FileAccess.file_exists(path):
		return true
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
		return true
	return ResourceLoader.exists(path)


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("cannot_read path=%s" % path)
		return ""
	return file.get_as_text()


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
