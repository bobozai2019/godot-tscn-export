# Godot Scene Bundle Export/Import MVP

[简体中文说明](./README.zh-CN.md)

A Godot tooling workspace for exporting a scene and its direct dependencies into one bundle, then importing that bundle into another project while keeping original `res://` structure.

## Installation

1. Install Godot 4.5+ (console/headless build recommended for harness runs).
2. Clone this repository.
3. Open the implementation worktree project:
   - `D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1`
4. In Godot Editor, enable the plugin (if disabled):
   - `Project > Project Settings > Plugins > Scene Bundle`

## Features

- Right-click/export workflow via harness CLI for scene bundle creation.
- Exports scene plus direct resource dependencies (textures, `.tres`, `.import`, `.godot/imported` artifacts, Spine atlas pages).
- Imports bundle into another project, preserving original folder structure.
- Optional C# script-reference stripping for cross-project loadability.
- Harness checks for migration correctness and smoke validation.

## Usage

### 1. Export a scene bundle

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$src = "D:\godot\game\Slay.the.Spire.2.Early.Access"
$script = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\harness\export_scene_bundle_cli.gd"
$out = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $src --script $script --scene=res://scenes/creature_visuals/test_subject.tscn --out=$out
```

### 2. Import into target project

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$dst = "D:\godot\project\sts-2-copy"
$script = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\harness\import_scene_bundle_cli.gd"
$bundle = "D:\godot\project\godot-tscn-export\.worktrees\feature-scene-bundle-mvp-phase1\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $dst --script $script --bundle=$bundle --preserve_original_paths=true --allow_script_errors=true --strip_csharp_scripts=true
```

### 3. Validate result

- Open imported scene in target project and confirm no missing non-script resources.
- Run harness checks in target project (`assets_migration_check.gd`, `combat_smoke_test.gd` where applicable).

## Notes

- Some projects may hang/crash on Godot headless shutdown due to native plugins. In that case, verify by file integrity + scene load checks.
- Script recursive dependencies are intentionally out of MVP scope.