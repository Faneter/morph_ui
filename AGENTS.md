# morph_ui 项目 Agent 工作流与架构约束

## 1. 子代理分工（Subagent Delegation）
- **明确触发阈值，避免小改动过度拆分**：
  - **委派子代理**：跨仓设计对比与迁移调研（如同时对比 `ledger`、`neuq-curriculum`、第三方开源库或 Flutter SDK 源码）、或涉及 `>= 5` 个文件的全库审计与跨组件族排查，优先委派只读 `research` 子代理，仅向主上下文回传“文件位置 + 关键行号 + 结论摘要”；涉及多个相互独立的组件族同步开发时，才按组件族并行拆分，主代理负责公共主题/导出对齐与最终验收。
  - **主代理直接闭环**：单个组件或组件族的常规实现、少量文件改动（`<= 3` 个源码文件）、专项 Widget 测试补充与 `example/` 演示更新，由主代理直接完成，避免子代理冷启动与上下文传递开销。

## 2. 搜索与文件阅读节流（Context & Token Hygiene）
- **限定搜索目录**：执行递归检索时显式限定源码子目录（`lib`、`test`、`example/lib`），严禁扫描 `.dart_tool`、`build`、`coverage`、`doc/api` 等产物与缓存目录。
- **定位后分段阅读**：先用 `rg` 或 `outline` 定位类、方法与行号，再按需分段读取（`slice` 或带 `StartLine`/`EndLine` 的 `read_file`），避免整文件反复重读大组件源码（如 `morph_floating_nav_bar.dart`）。

## 3. 单包架构与树摇红线（Architecture & Tree-Shaking Boundaries）
`morph_ui` 是 `publish_to: 'none'` 的私有双风格（Material 3 + Cupertino）自适应组件库，单包承载多组件族，必须严守以下边界以保证消费方 Release 产物可完整 TFA 树摇：
- **零静态资源**：根 `pubspec.yaml` 保持 `uses-material-design: false`，不内置图片、Lottie 或自定义字体，仅使用纯 Dart 绘制与标准 `IconData`。
- **最小依赖与新式导入**：根 `dependencies` 仅保留基础 Flutter UI 依赖（`flutter`、`material_ui: ^1.11.0`），严禁引入含原生二进制（`.so` / `.xcframework`）的重型插件；库内统一导入 `package:material_ui/material_ui.dart`（对齐 `sdk: ">=3.13.0 <4.0.0"`、`flutter: ">=3.47.0"` 与下游项目）。
- **预览严格隔离在 `example/`**：禁止在 `lib/` 中维护全局组件注册表或 Showcase/Gallery 页面，避免阻断 AOT 树摇；所有交互式演示与视觉切换统一放在 `example/`。
- **Shader 节制**：优先纯 Dart 与 `BackdropGroup` / `BackdropFilter.grouped` 等原生能力；若未来引入 `.frag` 仅限极轻量核心特效，重型视觉特效单独拆包（如 `morph_ui_effects`）。
- **分层目录与导出**：每个组件族按 `lib/src/<family>/` 组织，拆清「`ThemeExtension` 主题与数据模型 / 可插拔材质层 / 组件本体 / 自适应壳层」，提供组件族入口 `lib/<family>.dart` 并在 `lib/morph_ui.dart` 统一 `export`。组件须零业务耦合，双风格通过 `ThemeExtension`（如 `MorphUiStyle`）切换。

## 4. 代码编辑与测试规范（Edits, Analysis & Tests）
- **合并批量编辑**：同文件多处非重叠改动或关联多文件创建/修改，合并为单次批量编辑（`apply_edits` 或单次 `edit_file` 的 `Edits` 数组），减少工具轮次。
- **镜像测试结构与精准运行**：测试按组件族镜像拆分在 `test/<family>/*_test.dart`，避免堆叠单一巨型测试文件。迭代阶段先跑目标测试文件或 `-n` 过滤，确认通过后再执行全量回归。
- **交互与边界必测项**：新组件或改动交互逻辑时，须按需覆盖：
  1. 双风格渲染（Material / Cupertino）与亮暗色切换；
  2. 手势完整链路与系统中断（注意 Flutter 手势竞技场特性：`HorizontalDragGestureRecognizer` 在拖拽已启动后收到 `PointerCancelEvent` 会触发 `onHorizontalDragEnd` 而非 `onHorizontalDragCancel`，需在外层用 `Listener(onPointerCancel: ...)` 拦截防误触发）；
  3. RTL 镜像、无障碍语义（`Semantics` / `Tooltip`）、断点切换状态与滚动保活及懒加载行为。
- **改动验收必跑三步**：
  1. 根目录静态分析：`flutter analyze`（必须 `No issues found!`，严格满足 `analysis_options.yaml` 中的 `prefer_const_constructors`、`prefer_final_locals`、`use_super_parameters`、`avoid_print`）；
  2. 根目录全量测试：`flutter test`；
  3. 示例工程校验：涉及公共 API 或 `example/` 变更时，在 `example/` 执行 `flutter pub get`（依赖变更时）+ `flutter analyze`，确保演示页同步无告警。

## 5. 下游联调与文档同步（Consumer Integration & Docs）
- **本地覆写联调**：下游项目（如 `ledger`、`neuq-curriculum`）生产侧通过私有 Git tag（`ref: vX.Y.Z`）依赖，本地联调统一使用已 gitignore 的 `pubspec_overrides.yaml` 指向 `path: ../morph_ui`。
- **严禁提交锁文件与覆写文件**：`pubspec.lock`、`example/pubspec.lock`、`pubspec_overrides.yaml` 与 `example/pubspec_overrides.yaml` 均已加入 `.gitignore`，不得强行纳入版本控制。
- **同步文档与示例**：新增组件族或调整公共 API（`ThemeExtension`、导出符号、默认断点/行为）后，同步更新 `README.md` 与 `example/lib/main.dart`。

## 6. Git 提交规范（Git Commit Discipline）
- **按里程碑原子提交**：每完成一个经 `flutter analyze` 与对应 `flutter test` 验证通过的独立里程碑（如脚手架、主题/模型、核心组件、壳层、Bug 修复、测试集、`example/` 演示），主动检查 `git status` / `git diff --stat`，按 Conventional Commits 风格提交（如 `feat(navigation): ...`、`fix(navigation): ...`、`test(navigation): ...`、`feat(example): ...`、`docs: ...`）。
- **边界约束**：
  - 纯问答、只读调研、或用户明确要求“先看方案/暂不提交”时不执行提交；
  - 严禁盲目 `git add -A` 混入工作区无关变更或临时/忽略产物；
  - 未经用户明确要求，不执行 `git push` 或推送标签。

## 7. 长会话上下文管理
- 单个阶段性里程碑（如完成一个新组件族、专项重构或下游接入验收）并提交 Git 后，提醒用户可按需使用 `/compact` 压缩历史或新开会话承接后续独立任务，避免跨阶段历史持续挤占上下文窗口。
