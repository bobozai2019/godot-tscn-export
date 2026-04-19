# Godot 场景打包导出/导入 MVP

默认英文文档见：[README.md](./README.md)

这是一个 Godot 工具化工作区，用于把一个场景及其直接依赖打包为单个 bundle，并在另一个项目中导入，保持原始 `res://` 路径结构。

## 安装

1. 安装 Godot 4.5+（建议带 console/headless 可执行文件）。
2. 克隆本仓库。
3. 打开实现所在的 worktree 工程：
   - `D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1`
4. 在 Godot 编辑器中启用插件（若未启用）：
   - `Project > Project Settings > Plugins > Scene Bundle`

## 功能

- 通过 harness CLI 执行场景 bundle 导出。
- 导出场景及其直接依赖（纹理、`.tres`、`.import`、`.godot/imported`、Spine atlas 页贴图）。
- 在目标项目导入时支持保留原始目录结构。
- 可选剥离 C# 脚本引用，提升跨项目加载成功率。
- 提供迁移完整性与冒烟测试能力。

## 使用

### 1. 导出场景

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$src = "D:\godot\game\Slay.the.Spire.2.Early.Access"
$script = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\harness\export_scene_bundle_cli.gd"
$out = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $src --script $script --scene=res://scenes/creature_visuals/test_subject.tscn --out=$out
```

### 2. 导入到目标项目

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$dst = "D:\godot\project\sts-2-copy"
$script = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\harness\import_scene_bundle_cli.gd"
$bundle = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $dst --script $script --bundle=$bundle --preserve_original_paths=true --allow_script_errors=true --strip_csharp_scripts=true
```

### 3. 验证结果

- 在目标项目打开导入场景，确认非脚本资源无缺失。
- 运行 harness 检查（如 `assets_migration_check.gd`、`combat_smoke_test.gd`）。

## 说明

- 某些项目在 headless 退出阶段会因 native 插件导致卡住/崩溃，这时建议用“文件完整性 + 场景加载”作为判定。
- MVP 范围内不处理脚本递归依赖。