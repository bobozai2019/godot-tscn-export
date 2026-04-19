# Godot Scene Bundle Export/Import

[简体中文说明](./README.zh-CN.md)

A Godot 4 plugin and harness toolkit for exporting a scene (with direct dependencies) into a single ZIP bundle and importing it into another project.

## Project Structure

- `addons/scene_bundle/`
  - `plugin.gd` / `plugin.cfg`: editor plugin entry
  - `core/bundle/`: export logic and manifest helpers
  - `core/importer/`: import logic (with conflict handling)
  - `editor/`: editor UI helpers and import report logger
- `tests/harness/`: CLI harness scripts for export/import and migration checks
- `tests/unit/`: unit tests
- `project.godot`: plugin development project

## Installation

1. Install Godot 4.5+.
2. Clone this repository.
3. Open this repository root as a Godot project:
   - `D:\godot\project\godot-tscn-export`
4. Enable plugin (if disabled):
   - `Project > Project Settings > Plugins > Scene Bundle`

## Features

- FileSystem right-click export for `.tscn` scenes.
- Toolbar import button (`Import Scene Bundle`).
- Exports scene + direct dependencies (`.tscn/.tres/.res`, `.import`, `.godot/imported`, Spine atlas pages).
- Imports with conflict detection:
  - identical files are skipped
  - conflicting files are logged
  - default behavior is **do not overwrite conflicts**
- Import report written locally and conflict warning shown in editor.

## Usage

### Editor Workflow

1. Select a scene in FileSystem.
2. Right click `Export Scene Bundle...`.
3. Choose output ZIP path.
4. Click `Import Scene Bundle` in toolbar.
5. Select bundle ZIP and import.

### CLI Workflow

Export:

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$src = "D:\godot\game\Slay.the.Spire.2.Early.Access"
$script = "D:\godot\project\godot-tscn-export\tests\harness\export_scene_bundle_cli.gd"
$out = "D:\godot\project\godot-tscn-export\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $src --script $script --scene=res://scenes/creature_visuals/test_subject.tscn --out=$out
```

Import:

```powershell
$godot = "D:\godot\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe"
$dst = "D:\godot\project\sts-2-copy"
$script = "D:\godot\project\godot-tscn-export\tests\harness\import_scene_bundle_cli.gd"
$bundle = "D:\godot\project\godot-tscn-export\tests\artifacts\scene.bundle.zip"

& $godot --headless --path $dst --script $script --bundle=$bundle --preserve_original_paths=true --allow_script_errors=true --strip_csharp_scripts=true
```

## Import Conflict Report

Each import writes a JSON report to:

- `user://scene_bundle/import_logs/`

The report includes `written`, `identical`, `skipped_conflicts`, and `overwritten_conflicts`.

## Notes

- Script recursive dependencies are out of MVP scope.
- Some projects may print native-plugin shutdown errors in headless mode; prioritize file integrity + load checks for validation.