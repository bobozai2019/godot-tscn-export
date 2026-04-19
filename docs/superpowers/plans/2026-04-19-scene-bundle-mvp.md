# Godot Scene Bundle MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在 Godot 4.2/4.3 中实现“右键场景导出单文件 bundle + 新项目导入并可 load/instantiate”的稳定闭环。

**Architecture:** 采用“扫描器 -> manifest -> 打包 -> 导入计划 -> 路径修复 -> 运行性校验”的保守链路。MVP 保留原目录结构、不做脚本递归依赖解析，降低误修复与运行时断链风险。每阶段都设置稳定门禁，失败则先补回归测试再修复。

**Tech Stack:** GDScript (Godot 4.x), EditorPlugin, JSON manifest, ZIPReader/ZIPPacker, Godot headless batch harness

---

## 全局工程规则（必须执行）

- [ ] TDD：任何生产逻辑改动前，先写失败测试并确认失败原因正确。
- [ ] 缺陷修复：先新增复现用例，再修复，再跑全量。
- [ ] 可追溯：每个需求/缺陷必须关联 `REQ-*`/`BUG-*` 编号、测试用例路径、提交 ID、验证命令。
- [ ] 完成声明前必须执行 fresh verification（禁止“应该通过”类描述）。

## Harness 设计（先落地）

- [ ] 建立 `tests/harness/`：
  - `run_export_import_smoke.gd`（批处理入口）
  - `fixtures/`（源项目/目标项目样本）
  - `reports/`（JSON 报告，按时间戳归档）
- [ ] Harness 固定输出：
  - `bundle_id`
  - 导出/导入耗时
  - 失败步骤与错误文本
  - 入口场景 `load` 结果
  - 入口场景 `instantiate` 结果
  - 场景打开期错误计数（error/warning）
  - 渲染校验结果（最少一帧）
  - warning 列表
- [ ] CI/本地统一命令（示例）：
  - `godot --headless --path tests/harness --script run_export_import_smoke.gd`

---

### Phase 1: Manifest 与路径映射基线

**目标**
- 定义稳定 manifest schema 与路径映射规则（保留原目录结构，`res://x/y` -> `files/x/y`）。

**关键产物**
- `core/bundle/manifest.gd`
- `core/util/path_util.gd`
- manifest schema 文档（字段必填、版本策略）

**测试用例（先写）**
- [ ] `test_manifest_roundtrip_preserves_fields`
- [ ] `test_path_mapping_preserves_relative_structure`
- [ ] `test_manifest_version_rejects_unsupported`

**稳定门禁**
- [ ] 单元测试全绿
- [ ] manifest 示例可被导入器读取并校验
- [ ] 报告包含 schema version

---

### Phase 2: 导出扫描链路（不含脚本扫描）

**目标**
- 完成入口场景验证、Resource API 递归扫描、场景静态扫描（优先 `PackedScene.get_state()`）。

**关键产物**
- `core/scanner/dependency_scanner.gd`
- `core/scanner/resource_scanner.gd`
- `core/scanner/scene_scanner.gd`

**测试用例（先写）**
- [ ] `test_collects_scene_and_resource_dependencies`
- [ ] `test_scene_scan_collects_direct_node_scripts`
- [ ] `test_visited_paths_prevents_cycles`

**稳定门禁**
- [ ] 样本 UI/2D/3D 场景导出扫描通过
- [ ] 无 `@tool` 副作用触发（不实例化路径）
- [ ] 扫描报告包含 detected_by 来源

---

### Phase 3: 脚本静态扫描（仅直接挂载脚本）

**目标**
- 扫描场景直接挂载脚本中的字面量 `preload/load` 路径，不递归脚本依赖脚本。

**关键产物**
- `core/scanner/script_scanner.gd`
- 规则模块：literal load / dynamic load suspicion / input action / autoload suspicion

**测试用例（先写）**
- [ ] `test_script_scan_collects_literal_preload`
- [ ] `test_script_scan_collects_literal_load`
- [ ] `test_script_scan_does_not_recurse_script_to_script`
- [ ] `test_dynamic_load_is_warned_not_collected`

**稳定门禁**
- [ ] 规则命中率达到样本预期
- [ ] 误报可控（关键样本不产生阻塞假阳性）
- [ ] warning 带 source 与 line_hint

---

### Phase 4: 打包与右键导出入口

**目标**
- 提供 FileSystem Dock 右键 `.tscn` 导出，默认 zip 单文件输出，目录模式仅调试。

**关键产物**
- `plugin.gd`（右键菜单集成）
- `ui/export_panel.gd`
- `core/bundle/bundle_builder.gd`
- `core/bundle/zip_adapter.gd`

**测试用例（先写）**
- [ ] `test_context_menu_enabled_only_for_tscn`
- [ ] `test_export_produces_zip_with_manifest_and_files`
- [ ] `test_directory_mode_flag_kept_for_debug`

**稳定门禁**
- [ ] 手工回归：右键导出路径正确、参数预填正确
- [ ] zip 包结构稳定（manifest + files）
- [ ] 导出失败时有完整错误报告

---

### Phase 5: 导入、冲突检测与路径修复

**目标**
- 导入到隔离目录，不覆盖；修复 `.tscn/.tres/.res/.gd` 中 manifest 命中的字面量 `res://` 路径。

**关键产物**
- `core/importer/import_planner.gd`
- `core/importer/conflict_checker.gd`
- `core/importer/path_rewriter.gd`
- `core/importer/bundle_importer.gd`

**测试用例（先写）**
- [ ] `test_import_plan_maps_old_to_new_paths`
- [ ] `test_conflict_detects_existing_path_and_hash_mismatch`
- [ ] `test_rewriter_updates_known_literal_paths_only`
- [ ] `test_rewriter_does_not_change_dynamic_string_building`

**稳定门禁**
- [ ] 导入默认隔离目录成功
- [ ] 冲突不覆盖且可预览
- [ ] 路径修复有 dry-run 对照日志

---

### Phase 6: 严格运行性校验、报告与 Harness 全链路

**目标**
- 完成导入后“无报错打开 + instantiate + 最少一帧渲染”的严格校验；形成可追溯报告与回归机制。

**关键产物**
- `core/report/report_builder.gd`
- `core/report/logger.gd`
- `tests/harness/run_export_import_smoke.gd`
- `docs/testing/traceability_matrix.md`

**测试用例（先写）**
- [ ] `test_entry_scene_load_smoke`
- [ ] `test_entry_scene_instantiate_smoke`
- [ ] `test_entry_scene_open_without_errors`
- [ ] `test_entry_scene_render_one_frame_without_errors`
- [ ] `test_report_contains_warnings_conflicts_and_status`
- [ ] `test_harness_outputs_machine_readable_report`

**稳定门禁**
- [ ] Harness 在本地可重复运行 3 次结果一致
- [ ] 回归样本集全部通过
- [ ] 验收样本在目标项目中可无报错打开并正常显示
- [ ] 每个已知缺陷都有对应回归测试

---

### Phase 7: Editor GUI 工作流（右键导出 + 顶部导入）

**目标**
- 在 Godot 编辑器中提供完整 GUI 交互：
  - FileSystem 选中场景 -> 右键 `Export Scene Bundle...`
  - 顶部工具栏 `Import Scene Bundle` 按钮

**关键产物**
- `addons/scene_bundle/plugin.cfg`
- `addons/scene_bundle/plugin.gd`
- `addons/scene_bundle/editor/editor_logic.gd`
- `addons/scene_bundle/core/bundle/export_service.gd`
- `addons/scene_bundle/core/importer/import_service.gd`

**测试用例（先写）**
- [ ] `test_choose_scene_for_export_accepts_single_tscn`
- [ ] `test_choose_scene_for_export_rejects_multi_select`
- [ ] `test_choose_scene_for_export_rejects_non_scene`
- [ ] `test_suggest_bundle_filename`

**稳定门禁**
- [ ] 右键导出流程可完整执行：选择路径 -> 确认 -> 输出 zip
- [ ] 顶部导入流程可完整执行：选 zip -> 确认 -> 资源落盘
- [ ] 导入后可刷新 FileSystem 显示导入资源
- [ ] UI 失败反馈包含可读错误信息

---

## 缺陷处理标准流程（强制）

- [ ] 创建 `BUG-*` 条目并记录复现步骤。
- [ ] 先新增失败回归测试并确认失败。
- [ ] 实现最小修复。
- [ ] 运行相关测试 + harness 全链路。
- [ ] 在缺陷记录中补充：测试路径、提交 ID、验证结果。

## 阶段验收与里程碑

- M1（Phase 1-2）：扫描与 manifest 基线稳定。
- M2（Phase 3-4）：可用右键导出与 zip 单文件交付。
- M3（Phase 5）：导入/冲突/路径修复稳定。
- M4（Phase 6）：harness 与追溯体系闭环，达到可持续迭代标准。
