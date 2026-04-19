extends SceneTree

var _failures: Array[String] = []
var _combat: Node = null
var _step: int = 0
var _guard: int = 0
const MAX_GUARD_TICKS := 200


func _initialize() -> void:
	var scene := load("res://scenes/combat/combat_mvp.tscn")
	if scene == null:
		_fail("failed_to_load_combat_scene")
		_finish()
		return

	_combat = scene.instantiate()
	root.add_child(_combat)


func _process(_delta: float) -> bool:
	_guard += 1
	if _guard > MAX_GUARD_TICKS:
		_fail("smoke_test_guard_timeout")
		_finish()
		return true

	if _combat == null:
		return false

	if _step == 0:
		var stretch_mode: String = str(ProjectSettings.get_setting("display/window/stretch/mode", ""))
		var stretch_aspect: String = str(ProjectSettings.get_setting("display/window/stretch/aspect", ""))
		_expect(stretch_mode == "canvas_items", "stretch_mode_should_be_canvas_items")
		_expect(stretch_aspect == "expand", "stretch_aspect_should_be_expand")
		if not _expect_method("get_snapshot"):
			_finish()
			return true
		var initial: Dictionary = _combat.call("get_snapshot")
		_expect(initial["phase"] == "player", "initial_phase_should_be_player")
		_expect(int(initial["turn"]) == 1, "initial_turn_should_be_1")
		_expect(int(initial["energy"]) == 3, "initial_energy_should_be_3")
		_expect(int(initial["hand_count"]) == 5, "initial_hand_should_be_5")
		_expect(initial.has("enemies"), "initial_should_expose_enemies")
		if initial.has("enemies"):
			var enemies: Array = initial["enemies"]
			_expect(enemies.size() == 4, "initial_enemy_count_should_be_4")
		_expect(initial.has("living_enemy_count"), "initial_should_expose_living_enemy_count")
		if initial.has("living_enemy_count"):
			_expect(int(initial["living_enemy_count"]) == 4, "initial_living_enemy_count_should_be_4")
		var reward_panel: Node = _combat.find_child("RewardPanel", true, false)
		_expect(reward_panel != null, "reward_panel_should_exist")
		if reward_panel != null and reward_panel.get_parent() != null:
			_expect(reward_panel.get_parent().name != "OverlayVBox", "reward_panel_should_not_be_in_overlay_vbox")
		_expect(_combat.has_method("get_asset_report"), "combat_should_expose_asset_report")
		if _combat.has_method("get_asset_report"):
			var asset_report: Dictionary = _combat.call("get_asset_report")
			_expect(asset_report.has("missing_paths"), "asset_report_should_have_missing_paths")
			if asset_report.has("missing_paths"):
				var missing_paths: Array = asset_report["missing_paths"]
				_expect(missing_paths.is_empty(), "asset_report_missing_paths_should_be_empty")
		_expect(_combat.has_method("get_input_report"), "combat_should_expose_input_report")
		if _combat.has_method("get_input_report"):
			var input_report: Dictionary = _combat.call("get_input_report")
			_expect(input_report.has("blocked_card_paths"), "input_report_should_have_blocked_card_paths")
			if input_report.has("blocked_card_paths"):
				var blocked_paths: Array = input_report["blocked_card_paths"]
				_expect(blocked_paths.is_empty(), "card_input_should_not_be_blocked")
		_expect(_combat.has_method("get_player_visual_report"), "combat_should_expose_player_visual_report")
		if _combat.has_method("get_player_visual_report"):
			var player_visual_report: Dictionary = _combat.call("get_player_visual_report")
			var running_headless: bool = DisplayServer.get_name() == "headless"
			var loaded: bool = bool(player_visual_report.get("loaded", false))
			var using_fallback: bool = bool(player_visual_report.get("using_fallback_texture", true))
			if running_headless:
				_expect(using_fallback, "headless_should_use_player_fallback")
			else:
				_expect(loaded, "player_visual_scene_should_be_loaded")
				_expect(not using_fallback, "player_visual_should_not_use_fallback")
		_step = 1
		return false

	if _step == 1:
		if not _expect_methods(["get_snapshot", "debug_play_first_affordable_card"]):
			_finish()
			return true
		var before_click: Dictionary = _combat.call("get_snapshot")
		var played: bool = _combat.call("debug_play_first_affordable_card")
		_expect(played, "should_play_first_affordable_card")
		var after_play: Dictionary = _combat.call("get_snapshot")
		_expect(int(after_play["energy"]) < int(before_click["energy"]), "energy_should_decrease_after_card_click")
		_expect(int(after_play["hand_count"]) == int(before_click["hand_count"]) - 1, "hand_should_decrease_after_card_click")
		_step = 2
		return false

	if _step == 2:
		if not _expect_methods(["debug_end_turn", "get_snapshot"]):
			_finish()
			return true
		var end_turn_result: Dictionary = _combat.call("debug_end_turn")
		_expect(end_turn_result.get("ok", false), "end_turn_should_be_ok")
		var after_turn: Dictionary = _combat.call("get_snapshot")
		_expect(int(after_turn["turn"]) >= 1, "turn_should_be_valid_after_enemy_action")
		_expect(after_turn["phase"] == "player" or after_turn["phase"] == "finished", "phase_should_return_to_player_or_finish")
		_step = 3
		return false

	if _step == 3:
		if not _expect_method("run_self_check"):
			_finish()
			return true
		var self_check: Dictionary = _combat.call("run_self_check")
		_expect(bool(self_check.get("started", false)), "self_check_started")
		_expect(bool(self_check.get("played", false)), "self_check_played")
		_expect(bool(self_check.get("end_turn_ok", false)), "self_check_end_turn_ok")
		_expect(bool(self_check.get("reward_gate_ok", false)), "self_check_reward_gate_ok")
		_expect(bool(self_check.get("reward_flow_ok", false)), "self_check_reward_flow_ok")
		_step = 4
		return false

	if _step == 4:
		if not _expect_method("get_snapshot"):
			_finish()
			return true
		var snap: Dictionary = _combat.call("get_snapshot")
		_expect(int(snap["run_deck_count"]) >= 11, "run_deck_should_grow_after_reward")
		_expect(int(snap["turn"]) >= 1, "next_battle_turn_should_be_valid")
		_finish()
		return true

	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
	push_error("[SMOKE_TEST_FAIL] %s" % message)


func _expect_method(method_name: String) -> bool:
	var ok := _combat != null and _combat.has_method(method_name)
	_expect(ok, "missing_method:%s" % method_name)
	return ok


func _expect_methods(method_names: Array[String]) -> bool:
	var all_ok := true
	for method_name in method_names:
		if not _expect_method(method_name):
			all_ok = false
	return all_ok


func _finish() -> void:
	if _failures.is_empty():
		print("[SMOKE_TEST_PASS] combat_mvp")
		quit(0)
	else:
		print("[SMOKE_TEST_SUMMARY] failures=%s" % JSON.stringify(_failures))
		quit(1)
