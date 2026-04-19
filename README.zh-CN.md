# Godot 场景打包导出/导入

默认英文文档见：[README.md](./README.md)

这是一个 Godot 4 插件与测试工具集，用于将场景（及其直接依赖）导出为单个 ZIP，并导入到其他项目。

## 项目结构

- `addons/scene_bundle/`
  - `plugin.gd` / `plugin.cfg`：编辑器插件入口
  - `core/bundle/`：导出与 manifest 相关逻辑
  - `core/importer/`：导入与冲突处理逻辑
  - `editor/`：编辑器 UI 辅助与导入日志记录
- `tests/harness/`：导入导出与迁移校验脚本
- `tests/unit/`：单元测试
- `project.godot`：插件开发工程

## 安装

1. 安装 Godot 4.5+。
2. 克隆本仓库。
3. 直接以仓库根目录打开 Godot 工程：
   - `D:\godot\project\godot-tscn-export`
4. 启用插件（若未启用）：
   - `Project > Project Settings > Plugins > Scene Bundle`

## 功能

- FileSystem 中右键 `.tscn` 直接导出。
- 编辑器顶部工具栏一键导入（`Import Scene Bundle`）。
- 导出场景及其直接依赖（`.tscn/.tres/.res`、`.import`、`.godot/imported`、Spine atlas 页贴图）。
- 导入冲突处理：
  - 同内容文件跳过
  - 冲突文件记录日志
  - 默认 **不覆盖冲突文件**
- 导入后会在本地写报告，并在编辑器内给出冲突警示。

## 使用

### 编辑器工作流

1. 在 FileSystem 选中场景。
2. 右键 `Export Scene Bundle...`。
3. 选择导出 ZIP 路径。
4. 点击顶部 `Import Scene Bundle`。
5. 选择 bundle ZIP 并导入。

### CLI 工作流

导出：

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$src = "D:\godot\game\Slay.the.Spire.2.Early.Access"
$script = "D:\godot\project\godot-tscn-export\tests\harness\export_scene_bundle_cli.gd"
$out = "D:\godot\project\godot-tscn-export\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $src --script $script --scene=res://scenes/creature_visuals/test_subject.tscn --out=$out
```

导入：

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$dst = "D:\godot\project\sts-2-copy"
$script = "D:\godot\project\godot-tscn-export\tests\harness\import_scene_bundle_cli.gd"
$bundle = "D:\godot\project\godot-tscn-export\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $dst --script $script --bundle=$bundle --preserve_original_paths=true --allow_script_errors=true --strip_csharp_scripts=true
```

## 导入冲突日志

每次导入会写一份 JSON 报告到：

- `user://scene_bundle/import_logs/`

报告包含 `written`、`identical`、`skipped_conflicts`、`overwritten_conflicts` 等信息。

## 说明

- MVP 范围内不处理脚本递归依赖。
- 某些项目在 headless 退出阶段可能出现 native 插件相关报错，建议以文件完整性 + 场景加载结果作为最终判定。