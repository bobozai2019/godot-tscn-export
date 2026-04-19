# Godot 场景打包与导入插件设计文档

## 1. 文档信息

**文档名称**：Godot Scene Bundle 插件设计文档
**目标版本**：MVP v1 / Beta v1.5 / Release v2
**适用引擎**：Godot 4.x（首版建议锁定 Godot 4.2.x 或 4.3.x）
**文档目的**：定义一个采用保守设计的 Godot 编辑器插件，用于在项目内右键场景导出，将单个场景及其静态依赖打包为单文件 bundle，并在另一个项目中安全导入后可正常加载和运行。

---

## 2. 背景与目标

### 2.1 背景

在 Godot 项目开发中，开发者经常需要将某个场景从项目 A 迁移到项目 B，例如：

* 复用 UI 场景
* 迁移角色或敌人模块
* 拆分公共资源
* 将独立玩法 demo 合并进主项目
* 在团队协作中共享场景模板

Godot 本身支持复制 `.tscn`、脚本和资源文件，但对于复杂场景，手动迁移通常面临以下问题：

* 难以完整统计场景依赖
* 复制后资源路径可能失效
* 脚本中静态加载的资源容易漏掉
* 隐式依赖（Autoload、Input Map、插件）不容易察觉
* 导入到目标项目后可能产生路径冲突或 class_name 冲突

因此，需要一个**工程辅助型插件**，帮助开发者完成“静态依赖收集、打包、安全导入、风险提示”这一流程。

### 2.2 项目目标

本插件的目标不是做“万能无损迁移器”，而是做一个**保守、稳定、可维护**的迁移辅助工具。

核心目标如下：

1. 支持选择一个入口场景并生成 bundle。
2. 支持在 FileSystem Dock 中右键 `.tscn` 直接导出。
3. 自动收集大多数静态依赖资源。
4. 对场景直接依赖脚本中的静态资源引用进行补充扫描（不递归追踪脚本依赖脚本）。
5. 生成 manifest 清单，记录导出结果与风险项。
6. 支持在另一个项目中将 bundle 安全导入到隔离目录。
7. 在导入过程中执行有限范围的路径修复。
8. 对不确定项和工程级依赖提供明确报告，不假装完全成功。

### 2.3 非目标

以下内容明确不属于首版目标：

* 100% 自动识别全部动态依赖
* 自动修改目标项目的全部 ProjectSettings
* 自动合并复杂全局配置
* 自动解决所有资源语义冲突
* 跨任意 Godot 小版本无差异迁移
* 整个系统级模块的一键无损迁移
* 运行时 DLC / Mod 资源系统

---

## 3. 产品定位

### 3.1 一句话定位

一个用于 **Godot 场景静态打包、迁移、安全导入和依赖报告** 的编辑器插件。

### 3.2 核心设计哲学

本插件采用以下保守设计原则：

1. **扫描和报告优先于激进自动修复**
   优先让用户知道发生了什么，而不是替用户做不可逆的工程决策。

2. **安全导入优先于就地覆盖**
   所有导入内容默认进入隔离目录，避免污染目标项目。

3. **显式边界优先于虚假成功**
   对动态加载、隐式依赖、不确定情况，必须明确标记为风险项。

4. **manifest 驱动优先于隐式处理**
   所有导出与导入行为都由清单描述，便于调试、追踪、回滚和升级。

---

## 4. 用户场景

### 4.1 典型使用场景

#### 场景 A：迁移一个 UI 场景

* 用户选择 `res://ui/pause_menu.tscn`
* 插件递归收集贴图、主题、字体、脚本、音频
* 导出为 `pause_menu.bundle.zip`
* 在另一个项目中导入到 `res://imported/pause_menu/`
* 自动修复场景内引用路径
* 输出检测到的 Input Action 和 Autoload 依赖

#### 场景 B：共享一个敌人场景模板

* 用户选择 `res://actors/enemy_slime.tscn`
* 插件打包子场景、材质、动画、脚本
* 导入后用户只需处理少量单例依赖

#### 场景 C：迁移带脚本静态加载资源的功能模块

* 插件扫描到脚本中的 `preload("res://fx/hit.tscn")`
* 将对应特效场景纳入 bundle
* 并记录来源脚本和检测位置

### 4.2 不推荐使用的场景

* 高度依赖项目级全局状态的大型系统场景
* 资源路径全靠运行时拼接的项目
* 强依赖多个插件的复杂工程模块
* 需要直接覆盖目标项目现有资源结构的迁移

---

## 5. 能力边界

### 5.1 明确支持

插件首版明确支持以下能力：

1. 单入口场景导出
2. FileSystem Dock 右键菜单导出（仅 `.tscn`）
3. 资源层递归依赖收集
4. 场景节点树资源扫描
5. 脚本中的静态资源路径扫描（仅场景直接挂载脚本，不递归脚本间依赖）
6. 生成 manifest
7. 导出为 zip bundle（默认）或目录（调试）
8. 导入到隔离目录
9. 有限范围的资源路径修复
10. 冲突检测
11. 风险报告

### 5.2 明确不支持

插件首版明确不支持以下能力：

1. 完全自动处理动态资源路径拼接
2. 自动写入目标项目的 Autoload、Input Map、Layer 名称、Bus Layout
3. 全局配置自动合并
4. 自动覆盖目标项目资源
5. 自动解决所有 class_name 冲突
6. 运行时资源热更新和外部 pck 管理
7. 递归解析“脚本依赖脚本”的资源闭包

### 5.3 支持级别定义

为了避免误导，插件内部将能力区分为三类：

* **Confirmed（已确认）**：插件已明确检测到且成功收集/处理
* **Suspected（疑似）**：插件通过脚本分析或规则推断到的依赖或风险
* **Unknown（未知）**：插件明确无法确认，需要用户人工检查

---

## 6. 总体架构

### 6.1 架构概览

插件分为六个核心模块：

1. **Export UI 模块**：用户选择入口场景并启动导出
   - 包含 FileSystem Dock 右键导出入口（上下文动作）
2. **Dependency Scanner 模块**：递归扫描场景、资源、脚本依赖
3. **Bundle Builder 模块**：生成清单、复制文件、打包输出
4. **Import UI 模块**：用户选择 bundle 并预览导入结果
5. **Bundle Importer 模块**：解包、冲突检测、落盘、路径修复
6. **Report 模块**：导出和导入报告、日志、风险提示

### 6.2 模块关系

```text
Editor UI
 ├─ FileSystem Context Menu (.tscn)
 │   └─ Export Panel (pre-filled entry scene)
 │
 ├─ Export Panel
 │   └─ Dependency Scanner
 │       ├─ Resource Graph Builder
 │       ├─ Scene Tree Scanner
 │       └─ Script Static Analyzer
 │   └─ Bundle Builder
 │       ├─ Manifest Generator
 │       └─ File Packager
 │
 └─ Import Panel
     └─ Bundle Reader
     └─ Conflict Checker
     └─ Import Planner
     └─ Path Rewriter
     └─ Report Generator
```

---

## 7. 插件目录建议

建议插件自身目录结构如下：

```text
res://addons/scene_bundle/
  plugin.cfg
  plugin.gd
  icons/
  ui/
    export_panel.tscn
    export_panel.gd
    import_panel.tscn
    import_panel.gd
    preview_dialog.tscn
    preview_dialog.gd
  core/
    scanner/
      dependency_scanner.gd
      scene_scanner.gd
      resource_scanner.gd
      script_scanner.gd
    bundle/
      manifest.gd
      bundle_builder.gd
      bundle_reader.gd
      zip_adapter.gd
    importer/
      import_planner.gd
      conflict_checker.gd
      path_rewriter.gd
      bundle_importer.gd
    report/
      report_builder.gd
      logger.gd
    util/
      fs_util.gd
      path_util.gd
      regex_util.gd
      hash_util.gd
      godot_version_util.gd
```

---

## 8. 数据模型设计

### 8.1 Bundle Manifest

manifest 是整个系统的核心数据结构。建议使用 JSON，便于跨项目读取和调试。

#### manifest 示例

```json
{
  "bundle_format_version": "1.0",
  "bundle_name": "pause_menu",
  "bundle_id": "scene_bundle.pause_menu.20260419_120001",
  "godot_version": "4.2.2",
  "created_at": "2026-04-19T12:00:01Z",
  "entry_scene": "res://ui/pause_menu.tscn",
  "bundle_root": "pause_menu",
  "files": [
    {
      "src_path": "res://ui/pause_menu.tscn",
      "bundle_path": "files/ui/pause_menu.tscn",
      "type": "scene",
      "sha256": "...",
      "status": "confirmed"
    },
    {
      "src_path": "res://ui/pause_menu.gd",
      "bundle_path": "files/ui/pause_menu.gd",
      "type": "script",
      "sha256": "...",
      "status": "confirmed"
    }
  ],
  "dependencies": {
    "autoloads": [
      {
        "name": "GameState",
        "status": "suspected",
        "source": "res://ui/pause_menu.gd"
      }
    ],
    "input_actions": [
      {
        "name": "ui_cancel",
        "status": "suspected",
        "source": "res://ui/pause_menu.gd"
      }
    ],
    "addons": [
      {
        "path": "res://addons/some_plugin",
        "status": "suspected"
      }
    ]
  },
  "warnings": [
    {
      "code": "DYNAMIC_LOAD",
      "severity": "warning",
      "message": "Dynamic resource load detected",
      "source": "res://ui/pause_menu.gd",
      "line_hint": 42
    }
  ]
}
```

### 8.2 内部对象模型

建议内部定义以下对象：

#### BundleFileRecord

* `src_path: String`
* `bundle_path: String`
* `resource_type: String`
* `hash: String`
* `status: String`
* `detected_by: PackedStringArray`
* `notes: PackedStringArray`

#### WarningRecord

* `code: String`
* `severity: String`
* `message: String`
* `source_file: String`
* `line_hint: int`
* `details: Dictionary`

#### ImportConflictRecord

* `conflict_type: String`
* `target_path: String`
* `existing_hash: String`
* `incoming_hash: String`
* `resolution: String`

#### ImportPlan

* `bundle_root: String`
* `target_root: String`
* `file_mappings: Array`
* `conflicts: Array`
* `rewrites: Array`
* `warnings: Array`

---

## 9. 导出流程设计

### 9.1 用户流程

1. 用户在 FileSystem Dock 右键某个 `.tscn` 并选择“Export Scene Bundle”，或打开 Export Panel 手动选择
2. 插件自动填充或手动确认入口场景 `.tscn`
3. 指定输出位置和 bundle 名称
4. 插件执行依赖扫描
5. 展示导出预览：

   * 文件列表
   * 风险项
   * 疑似依赖
6. 用户确认导出
7. 插件生成目录或 zip
8. 输出导出报告

### 9.2 技术流程

#### Step 1：验证入口场景

* 检查路径存在
* 检查文件后缀 `.tscn` / `.scn`
* 尝试 `load()` 验证可解析

#### Step 2：资源图扫描

输入：入口场景路径
输出：初始资源图

使用：

* `ResourceLoader.get_dependencies(path)`
* 递归深度优先或广度优先遍历

处理目标：

* `.tscn/.scn`
* `.gd`
* `.tres/.res`
* 常见贴图、音频、字体、shader、mesh、动画资源

#### Step 3：场景树补充扫描

* 优先加载 `PackedScene` 并通过 `PackedScene.get_state()` 做静态扫描
* 默认不实例化场景，避免触发 `@tool` 脚本副作用
* 遍历节点声明与属性
* 收集显式挂载的脚本和资源引用

检查点包括：

* `node.get_script()`
* 材质属性
* SpriteFrames
* AudioStream
* Theme
* Font
* AnimationPlayer / AnimationLibrary
* TileSet / Navigation / Particles 相关资源

#### Step 4：脚本静态分析

仅对“场景或其子场景节点直接挂载的 `.gd` 文件”执行文本扫描。
不递归扫描脚本依赖脚本（例如 `preload("res://x.gd")` 再引用其他资源）。

首版识别规则：

* `preload\("res://..."\)`
* `load\("res://..."\)`
* `ResourceLoader.load\("res://..."\)`
* `Input\.is_action_.*\("..."\)`
* `InputMap\.has_action\("..."\)`

首版风险规则：

* 检测含有 `load(` 但参数不是字面量字符串
* 检测字符串拼接形式的 `res://`
* 检测对疑似单例名的访问

#### Step 5：生成文件记录

对所有确认文件生成 `BundleFileRecord`，并保留相对于 `res://` 的原始目录结构映射到 bundle 内：

* `res://ui/pause_menu.tscn` -> `files/ui/pause_menu.tscn`
* `res://ui/pause_menu.gd` -> `files/ui/pause_menu.gd`
* `res://fx/hit.tscn` -> `files/fx/hit.tscn`

说明：MVP 不做按类型重排，优先保证路径稳定性，降低导入后脚本字符串路径失效风险。

#### Step 6：生成 manifest

记录：

* 文件清单
* 入口场景
* 依赖推断结果
* 风险列表
* Godot 版本
* 扫描摘要

#### Step 7：复制与打包

* 先输出临时 bundle 目录
* 默认压缩为 zip 单文件输出（满足跨项目传输）
* 保留目录输出选项，仅用于调试

---

## 10. 依赖扫描策略

### 10.1 依赖来源分类

依赖来源分三层：

1. **资源系统层**：通过 Godot 资源依赖 API 可直接获取
2. **场景结构层**：通过节点树和资源属性遍历补齐
3. **脚本静态层**：通过扫描 `.gd` 源码补齐显式字面量引用

### 10.2 资源系统层

#### 能力

* 快速获取大部分直接依赖
* 适合作为递归扫描起点

#### 风险

* 不能覆盖所有脚本层逻辑
* 对动态加载无能为力

### 10.3 场景结构层

通过反射式检查节点属性，补充以下资源：

* `script`
* `material`
* `texture`
* `theme`
* `font`
* `mesh`
* `animation libraries`
* `audio stream`
* `particle process material`
* `tile set`

建议提供资源访问器工具，按 `Variant` 类型识别 `Resource` 并递归加入图谱。

### 10.4 脚本静态层

#### 可确认规则

通过正则和轻量语法分析识别：

* `preload("res://...")`
* `load("res://...")`
* `ResourceLoader.load("res://...")`

扫描边界（MVP 强约束）：

* 仅扫描场景直接挂载脚本集合
* 不沿着脚本引用继续递归扫描其他脚本

#### 疑似规则

* 字符串拼接中出现 `res://`
* 变量参与的 `load()`
* 特定命名的单例调用
* Input Action 字面量

#### 不处理

* 完整 AST 语义求值
* 任意表达式执行模拟
* 跨脚本数据流分析

### 10.5 扫描结果去重

需要建立 `visited_paths` 集合，避免重复扫描和循环依赖。

### 10.6 分类结果

每个依赖项需记录：

* 来源路径
* 检测手段（resource_api / scene_scan / script_scan）
* 确认状态
* 资源类型

---

## 11. 导入流程设计

### 11.1 用户流程

1. 用户打开 Import Panel
2. 选择 bundle 文件或 bundle 目录
3. 插件读取 manifest
4. 用户指定导入目标根目录（默认 `res://imported/<bundle_name>/`）
5. 插件执行冲突检测与导入预览
6. 用户确认导入
7. 插件落盘文件并执行路径修复
8. 输出导入报告

### 11.2 导入设计原则

* 默认导入到隔离目录
* 不覆盖已有文件
* 不自动修改全局项目配置
* 所有路径修复都要基于 manifest 显式进行

### 11.3 技术流程

#### Step 1：读取 bundle

* 解压 zip 到临时目录，或直接读取 bundle 目录
* 验证 manifest 格式版本
* 检查 Godot 版本兼容提示

#### Step 2：构建 ImportPlan

* 计算 bundle 中每个文件的目标路径
* 建立旧路径 -> 新路径映射
* 检测路径冲突与潜在 class_name 冲突

#### Step 3：生成预览

预览内容：

* 将创建的文件列表
* 将导入的入口场景位置
* 冲突列表
* 风险列表
* 不会自动处理的依赖项

#### Step 4：执行文件落盘

* 创建目标目录
* 复制文件到目标路径
* 按顺序写入，出现错误时中止并报告

#### Step 5：路径修复

对以下文件尝试修复内部路径：

* `.tscn`
* `.tres`
* `.res`
* `.gd`（仅替换字面量 `res://` 路径，且路径命中 manifest 映射时）

原则：

* 仅处理 manifest 已知旧路径
* 使用旧路径 -> 新路径映射执行替换
* 替换前后保留备份或临时副本

#### Step 6：结果校验

* 尝试重新 `load()` 入口场景
* 尝试 `instantiate()`，并将场景加入临时树执行最少一帧渲染流程
* 校验导入后文本资源引用的非脚本依赖（`.tscn/.tres/.res`）均存在且可加载
* 若出现 parse error / missing resource / instantiate 失败，则判定导入失败
* 仅在“无错误打开 + 可实例化 + 关键可视资源可加载”时判定通过

---

## 12. 路径修复设计

### 12.1 修复范围

路径修复限定在以下场景：

1. bundle 内文件在导入后发生目录迁移
2. 资源文件中的路径仍指向原始项目路径

### 12.2 修复方法

#### 方法 A：文本型修复（优先）

对于 `.tscn` / `.tres` / `.gd` 等文本文件：

* 读取文本
* 仅替换 manifest 中记录且可一一映射的旧路径
* 重新保存

优点：简单、可控、易调试。
风险：必须保证替换策略精确，不误伤普通字符串内容。

对 `.gd` 的额外限制：

* 仅处理字面量字符串中的完整 `res://` 路径
* 不处理字符串拼接、格式化构造、变量拼装路径
* 任何无法确认的情况只报 warning，不自动改写

#### 方法 B：资源重存（可选增强）

对于部分资源类型：

* load 资源
* 修改内部引用
* save 资源

首版不建议大量依赖该方法，因为不同资源类型行为差异较大。

### 12.3 修复安全策略

* 只修复 `res://` 路径
* 只修复 manifest 已知文件
* 替换前后生成日志
* 提供 dry-run 模式输出拟修复项

### 12.4 风险

* 文本替换可能误替换用户业务字符串
* 某些二进制资源无法直接文本修复
* 某些 Godot 资源内部引用不一定是显式路径

因此首版建议以**文本型资源优先**，并在 manifest 中保留“已执行修复”的记录。

---

## 13. 冲突检测设计

### 13.1 冲突类型

#### 文件路径冲突

目标路径已存在同名文件。

#### 内容冲突

同路径文件存在但 hash 不同。

#### class_name 冲突

导入脚本声明了和目标项目中已有脚本相同的 `class_name`。

#### bundle 名称冲突

目标隔离目录已存在相同 bundle 目录。

### 13.2 首版处理策略

* 默认不覆盖
* 冲突项标为阻塞或警告
* 用户需要选择新导入目录或重命名 bundle

### 13.3 class_name 冲突检测策略

* 扫描导入 bundle 内 `.gd` 文件中的 `class_name`
* 扫描目标项目现有脚本中的 `class_name`
* 若同名且路径不同，标记 warning 或 error

首版仅提示，不自动改名。

---

## 14. 风险报告设计

### 14.1 报告目标

让用户明确知道：

* 插件已经做了什么
* 哪些东西确认完整
* 哪些东西可能漏掉
* 哪些工程依赖需要手动处理

### 14.2 报告分类

#### Export Report

* 文件总数
* 按类型统计
* 已确认依赖
* 疑似依赖
* 风险项

#### Import Report

* 创建文件数
* 修复路径数
* 冲突项
* 未处理全局配置项
* 入口场景验证结果

### 14.3 风险级别

* `info`
* `warning`
* `error`

### 14.4 常见 warning code

* `DYNAMIC_LOAD`
* `AUTOLOAD_DEPENDENCY`
* `INPUT_ACTION_DEPENDENCY`
* `ADDON_DEPENDENCY`
* `CLASS_NAME_CONFLICT`
* `GODOT_VERSION_MISMATCH`
* `UNSUPPORTED_RESOURCE_TYPE`
* `ENTRY_SCENE_RELOAD_FAILED`

---

## 15. 用户界面设计

### 15.1 Export Panel

字段建议：

* Entry Scene
* Bundle Name
* Output Path
* Output Mode（Directory / Zip）
* Include Script Static Scan（开关）
* Preview Button
* Export Button

补充入口建议：

* FileSystem Dock 右键 `.tscn` -> `Export Scene Bundle`
* 右键进入时自动填充 Entry Scene，并直接打开预览面板

预览区：

* 文件树
* 风险列表
* 统计摘要

### 15.2 Import Panel

字段建议：

* Bundle File / Bundle Directory
* Target Root（默认 `res://imported/<bundle_name>/`）
* Dry Run（开关）
* Preview Import
* Import

预览区：

* 目标文件树
* 路径映射摘要
* 冲突列表
* 风险列表

### 15.3 交互原则

* 所有执行前都有预览
* 所有 warning 可点击展开查看来源文件
* 阻塞性错误不允许继续导入
* 所有日志支持复制或导出文本

---

## 16. 版本规划

### 16.1 MVP（建议首发范围）

#### 目标

做出稳定的基础导出/导入闭环。

#### 功能

* 单入口场景导出
* FileSystem Dock 右键导出入口
* 资源 API 递归扫描
* 场景树补充扫描
* 脚本静态扫描（仅支持场景直接挂载脚本中的 `preload/load` 字面量）
* manifest 生成
* zip 单文件输出（默认）+ 目录输出（调试）
* 安全导入到隔离目录
* 文本型资源路径修复（`.tscn/.tres/.res/.gd` 的受限规则）
* 风险与冲突报告

#### 不做

* class_name 冲突深度处理
* Autoload / Input 配置导出建议文件
* 更新已导入 bundle
* 差量导入
* 脚本依赖脚本的递归扫描与闭包解析

### 16.2 Beta

#### 增强项

* 检测更多 Input Action 模式
* 检测疑似 Autoload 访问
* class_name 冲突扫描
* 导出 dependency_report.json
* 更强的路径修复日志
* dry-run 导入模式

### 16.3 Release v2

#### 可选增强

* 多入口场景 bundle
* bundle 升级与更新机制
* 导入后引用验证工具
* 更精细的规则配置
* 部分全局配置导出建议文件（非自动应用）

---

## 17. 稳定性策略

### 17.1 保守设计点

1. 默认隔离目录导入
2. 默认不覆盖现有文件
3. 默认不写入 ProjectSettings
4. 只处理 manifest 已知资源路径
5. 把不确定项显式标为 warning

### 17.2 可持续维护策略

* 锁定首发引擎版本范围
* 使用 manifest version 控制兼容
* 模块化拆分扫描器和导入器
* 所有高风险规则都配套测试样例

### 17.3 错误恢复策略

* 导入前生成 ImportPlan
* 执行中任一关键步骤失败时中止
* 输出已落盘文件列表
* 建议用户删除目标隔离目录进行回滚

首版不需要做复杂事务回滚，但必须保证错误报告可定位。

---

## 18. 测试策略

### 18.1 测试目标

保证插件在保守范围内稳定运行，避免“假成功”和“静默失败”。

同时满足以下工程约束：

* TDD（先写失败测试，再实现最小修复）
* 问题可追溯（问题 -> 用例 -> 修复提交 -> 验证结果）
* 具备可重复执行的自动化 harness

### 18.2 测试层次

#### 单元测试

覆盖：

* 路径映射
* manifest 读写
* 正则扫描
* 资源分类
* hash 计算

#### 集成测试

覆盖：

* 导出完整流程
* 导入完整流程
* 路径修复
* 冲突检测
* 入口场景重新加载

#### 样本项目回归测试

准备多个小型 Godot 测试项目。

#### Harness 自动化测试

建立 `test_harness`（编辑器批处理 + 样本项目驱动）执行以下流程：

1. 在源项目执行导出（固定输入场景）
2. 在目标项目执行导入（固定目标目录）
3. 执行入口场景 `load + instantiate` smoke 校验
3. 执行入口场景严格打开校验：`load + instantiate + 最少一帧渲染流程`
4. 汇总错误、warning、缺失资源与耗时
5. 生成可归档测试报告（含时间戳与 bundle_id）

要求：harness 命令可在 CI 与本地一致运行，输出稳定、可对比。

### 18.3 TDD 与缺陷回归策略

* 新功能：先新增失败测试，再实现功能，最后回归全量测试。
* 缺陷修复：先新增“可复现该缺陷”的失败回归用例，再修复实现。
* 禁止无测试直接改逻辑后宣称修复成功。
* 每个缺陷必须关联：
  * 问题编号
  * 触发样本或最小复现输入
  * 新增测试用例路径
  * 修复提交 ID
  * 验证命令与结果
### 18.4 必备测试样本

1. 纯 UI 场景
2. 2D 场景 + 贴图 + 音频
3. 3D 场景 + 材质 + mesh
4. 子场景嵌套
5. 含 `.tres` / `.res`
6. 含 `preload`
7. 含字面量 `load`
8. 含动态拼接 `load`
9. 含 Input Action
10. 含疑似 Autoload 访问
11. 含 `class_name`
12. 含 addon 路径引用
13. 导入到已有同名目录的项目

### 18.5 验收标准

MVP 验收建议：

* 纯静态场景迁移成功率高
* 无动态加载的普通场景可导出导入并“无报错打开 + 可实例化 + 可正常显示”
* 动态加载场景会被明确标 warning，而不是沉默漏掉
* 导入默认不破坏目标项目
* harness 全流程可重复执行并产出报告

---

## 19. 技术风险与应对

### 19.1 动态加载无法完全识别

**风险**：遗漏运行时资源
**应对**：仅承诺静态扫描；发现疑似动态模式时输出 warning。

### 19.2 资源路径修复误伤

**风险**：文本替换误修改非资源字符串
**应对**：仅替换 manifest 中已知旧路径，且只处理 `res://` 完整字面量。

### 19.3 隐式工程依赖导致“导入成功但运行失败”

**风险**：用户误以为 bundle 完整
**应对**：单独展示 Autoload / Input / 插件依赖区块，并在文案上明确“未自动处理”。

### 19.4 Godot 版本差异

**风险**：导出项目与导入项目资源兼容性不同
**应对**：manifest 记录引擎版本；版本不匹配时显式警告。

### 19.5 class_name 冲突

**风险**：脚本加载或编辑器识别异常
**应对**：Beta 开始增加扫描，首版至少保留风险提示接口。

---

## 20. 关键实现建议

### 20.1 首版先使用文本资源

Godot 的 `.tscn`、`.tres` 文本格式天然适合调试和路径修复。首版应优先支持文本资源路径修复，不急于覆盖所有二进制资源情形。

### 20.2 内部目录构建先于 zip 输出

用户交互层默认输出 zip 单文件；实现层始终先构建 bundle 目录再压缩，便于调试和问题定位。

### 20.3 先做扫描图谱，再做 UI

先把这些核心模块做稳：

* dependency scanner
* manifest generator
* import planner
* path rewriter

UI 可以薄一点，但底层一定要可测试。

### 20.4 所有规则都可插拔

比如脚本扫描器可以做成规则列表：

* `LiteralLoadRule`
* `DynamicLoadSuspicionRule`
* `InputActionRule`
* `AutoloadSuspicionRule`

这样方便后期扩展，不会把逻辑写死。

---

## 21. 建议开发顺序

### 阶段 1：底层能力

1. Manifest 数据结构
2. 文件分类与路径映射
3. Resource API 递归扫描
4. 场景树扫描
5. bundle 目录导出

### 阶段 2：导入闭环

1. bundle 读取
2. import plan 生成
3. 文件复制到隔离目录
4. `.tscn/.tres` 路径修复
5. 入口场景重载验证

### 阶段 3：增强扫描

1. 脚本静态扫描
2. warning 系统
3. 冲突检测
4. 导入预览 UI

### 阶段 4：体验与测试

1. 报告页面
2. zip 打包
3. 测试项目样本库
4. 回归测试与 bug 修复

---

## 22. 成功标准

本插件被认为成功，不是因为它“什么都能迁”，而是因为它满足以下条件：

1. 对普通静态场景迁移足够省事。
2. 对复杂场景不隐瞒风险。
3. 默认不会破坏目标项目。
4. 出问题时用户能知道问题大致在哪里。
5. 插件逻辑边界清晰，后续可以持续维护。

---

## 23. 最终结论

本项目在保守设计下具备较高工程可行性。首版应聚焦于“单入口场景 + 静态依赖打包 + 隔离导入 + 路径修复 + 风险报告”这一闭环。

只要明确不追求以下目标：

* 100% 自动识别全部运行时依赖
* 自动处理全部项目级配置
* 自动解决所有冲突

那么该插件完全可以实现为一个：

**可用、可解释、可维护、低破坏性** 的 Godot 编辑器工具。

它的价值不在于替代所有人工判断，而在于显著降低场景迁移的重复劳动和遗漏风险。

---

## 24. 后续文档建议

建议在本设计文档之后继续补充三份配套文档：

1. **技术设计文档（TDD）**：类设计、方法签名、模块接口
2. **测试用例文档**：样本项目、覆盖矩阵、回归策略
3. **开发计划文档**：里程碑、任务拆分、风险跟踪
