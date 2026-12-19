# morph_ui 项目 Agent 工作流与架构约束

## 1. 子代理分工（Subagent Delegation）
- **明确触发阈值，避免小改动过度拆分**：
  - **委派子代理**：跨仓设计对比与迁移调研（如同时对比 `ledger`、`neuq-curriculum`、第三方开源库或 Flutter SDK 源码）、或涉及 `>= 5` 个文件的全库审计与跨组件族排查，优先委派只读 `research` 子代理，仅向主上下文回传“文件位置 + 关键行号 + 结论摘要”；涉及多个相互独立的组件族同步开发时，才按组件族并行拆分，主代理负责公共主题/导出对齐与最终验收；需要浏览器实拍视觉实验室（`tool/*.html`）时，委派 `browser` 子代理执行截图与对比。
  - **主代理直接闭环**：单个组件或组件族的常规实现、少量文件改动（`<= 3` 个源码文件）、专项 Widget 测试补充与 `example/` 演示更新，由主代理直接完成，避免子代理冷启动与上下文传递开销。

## 2. 搜索与文件阅读节流（Context & Token Hygiene）
- **限定搜索目录**：执行递归检索时显式限定源码与工具子目录（`lib`、`lib/shaders`、`test`、`example/lib`、`tool`），严禁扫描 `.dart_tool`、`build`、`coverage`、`doc/api` 等产物与缓存目录。
- **定位后分段阅读**：先用 `rg` 或 `outline` 定位类、方法与行号，再按需分段读取（`slice` 或带 `StartLine`/`EndLine` 的 `read_file`），避免整文件反复重读大组件源码（如 `morph_floating_nav_bar.dart`）。

## 3. 单包架构与树摇红线（Architecture & Tree-Shaking Boundaries）
`morph_ui` 是 `publish_to: 'none'` 的私有双风格（Material 3 + Cupertino）自适应组件库，单包承载多组件族，必须严守以下边界以保证消费方 Release 产物可完整 TFA 树摇：
- **零静态资源**：根 `pubspec.yaml` 保持 `uses-material-design: false`，不内置图片、Lottie 或自定义字体，仅使用纯 Dart 绘制与标准 `IconData`。
- **最小依赖与新式导入**：根 `dependencies` 仅保留基础 Flutter UI 依赖（`flutter`、`material_ui: ^1.11.0`），严禁引入含原生二进制（`.so` / `.xcframework`）的重型插件；库内统一导入 `package:material_ui/material_ui.dart`（对齐 `sdk: ">=3.13.0 <4.0.0"`、`flutter: ">=3.47.0"` 与下游项目）。
- **预览与调试工具严格隔离**：禁止在 `lib/` 中维护全局组件注册表、Showcase/Gallery 或可视化调试工具，避免阻断 AOT 树摇；交互式演示统一放在 `example/`，独立可视化标定工具统一放在 `tool/`。
- **Shader 节制**：核心包仅保留极轻量基础特效着色器（如 `lib/shaders/liquid_glass.frag`）；重型或多套视觉特效须单独拆包（如 `morph_ui_effects`）。
- **分层目录与导出**：每个组件族按 `lib/src/<family>/` 组织，拆清「`ThemeExtension` 主题与数据模型 / 可插拔材质层 / 组件本体 / 自适应壳层」，提供组件族入口 `lib/<family>.dart` 并在 `lib/morph_ui.dart` 统一 `export`。组件须零业务耦合，双风格通过 `ThemeExtension`（如 `MorphUiStyle`）切换。

## 4. Shader 与视觉实验室规范（Shaders & Visual Calibration）
- **包内资源键对齐**：`pubspec.yaml` 的 `flutter.shaders` 必须声明为 `packages/morph_ui/shaders/<name>.frag`（对应源码 `lib/shaders/<name>.frag`），并与 Dart 侧 `assetKey` 严格一致，防止下游消费方打包缺失着色器。
- **Impeller `ImageFilter.shader` 三大防呆**：
  1. **禁止外包重度 `ImageFilter.compose(blur)`**：外层 blur 会撑大输入纹理边界 `u_size` 导致折射边漂移到控件外部，且会糊掉可折射背景细节；柔化采样应在着色器内完成（如物理像素高斯盘采样）。
  2. **物理像素 + 全局矩形边界保护**：Impeller 传入的 `u_size` 可能是全屏纹理尺寸而非控件尺寸，禁止用归一化 UV 比例做位移折射；统一传入物理像素参数（逻辑像素 × `dpr`）与控件全局矩形 `u_rect`（`GlobalKey` 采集），并处理 `#ifdef IMPELLER_TARGET_OPENGLES` 的 Y 轴翻转。
  3. **无报错自动降级**：在 Skia、Web 或无 Shader 支持的测试环境下必须自动回退至 `BackdropFilter.grouped`，并保留 `debugIsSupportedOverride` 测试钩子。
- **Uniform 槽位契约**：修改 `.frag` 的 `uniform` 顺序或数量（`slots 0..1` 固定为 `u_size`）时，必须在对应测试（如 `test/navigation/morph_liquid_glass_shader_test.dart`）同步校验槽位绑定与 `impellerc` 编译。
- **先实验室标定，再写生产参数**：涉及折射、色散、透光率等纯单测无法评估观感的参数调优，优先在 `tool/`（如 `tool/liquid_glass_lab.html`）搭建自包含 WebGL2 沙盒复现真实边界条件（含全屏 `u_size`），通过本地临时静态服务 + `browser` 子代理实拍亮/暗色对比定参后，再同步回 `lib/` 并立即关闭临时服务。

## 5. 代码编辑与测试规范（Edits, Analysis & Tests）
- **合并批量编辑**：同文件多处非重叠改动或关联多文件创建/修改，合并为单次批量编辑（`apply_edits` 或单次 `edit_file` 的 `Edits` 数组），减少工具轮次。
- **镜像测试结构与精准运行**：测试按组件族镜像拆分在 `test/<family>/*_test.dart`，避免堆叠单一巨型测试文件。迭代阶段先跑目标测试文件或 `-n` 过滤，确认通过后再执行全量回归。
- **交互与边界必测项**：新组件或改动交互逻辑时，须按需覆盖：
  1. 双风格渲染（Material / Cupertino）、亮暗色切换与超椭圆形态；
  2. 手势完整链路与系统中断（Flutter 的 `HorizontalDragGestureRecognizer` 在拖拽已启动后收到 `PointerCancelEvent` 会触发 `onHorizontalDragEnd` 而非 `onHorizontalDragCancel`，需在外层用 `Listener(onPointerCancel: ...)` 拦截防误触发）；
  3. 滚动联动行为（`scrollBehavior` 折叠/隐藏）、RTL 镜像、无障碍语义（`Semantics` / `Tooltip`）、断点切换状态与滚动保活、懒加载以及 Shader 加载/槽位/降级逻辑。
- **改动验收必跑三步**：
  1. 根目录静态分析：`flutter analyze`（必须 `No issues found!`，严格满足 `analysis_options.yaml` 中的 `prefer_const_constructors`、`prefer_final_locals`、`use_super_parameters`、`avoid_print`）；
  2. 根目录全量测试：`flutter test`；
  3. 示例工程校验：涉及公共 API 或 `example/` 变更时，在 `example/` 执行 `flutter pub get`（依赖变更时）+ `flutter analyze`，确保演示页同步无告警。

## 6. 下游联调、排障与文档同步（Consumer Integration, Triage & Docs）
- **本地覆写联调**：下游项目（如 `ledger`、`neuq-curriculum`）生产侧通过私有 Git tag（`ref: vX.Y.Z`）依赖，本地联调统一使用已 gitignore 的 `pubspec_overrides.yaml` 指向 `path: ../morph_ui`。
- **排障先分界**：下游反馈视觉/交互异常时，优先核对消费端三项前提：① 当前外观是否仍停留在 `MorphUiStyle.material`（零模糊）；② 是否显式启用了目标后端（如 `MorphGlassEffect.shader`）；③ 本地 `pubspec_overrides.yaml` 是否仍在生效并屏蔽了目标 Git tag。
- **切回正式 tag 提醒清理覆写**：下游升级 `ref: vX.Y.Z` 验收时，提醒确认或移除本地 `pubspec_overrides.yaml`，确保验证的是目标版本而非本地工作副本；在 `morph_ui` 仓库工作时，未经用户要求不主动修改下游仓库文件。
- **严禁提交锁文件与覆写文件**：`pubspec.lock`、`example/pubspec.lock`、`pubspec_overrides.yaml` 与 `example/pubspec_overrides.yaml` 均已加入 `.gitignore`，不得强行纳入版本控制。
- **同步文档与示例**：新增组件族或调整公共 API（`ThemeExtension` 字段、导出符号、默认断点/参数）后，同步更新 `README.md` 与 `example/lib/main.dart`。

## 7. Git 提交与发版规范（Git Commit & Release Discipline）
- **按里程碑原子提交**：每完成一个经 `flutter analyze` 与对应 `flutter test` 验证通过的独立里程碑（如主题/模型、核心组件、壳层、Bug 修复、测试集、视觉实验室、`example/` 演示），主动检查 `git status` / `git diff --stat`，按 Conventional Commits 风格提交（如 `feat(navigation): ...`、`fix(navigation): ...`、`test(navigation): ...`、`tool(navigation): ...`、`feat(example): ...`、`docs: ...`、`chore(release): ...`）。
- **发版与打 Tag 四步清单**（仅在用户明确要求发版/打 tag 时执行）：
  1. 同步更新 `pubspec.yaml` 版本号与 `README.md` 中的示例 `ref: vX.Y.Z` 及新增参数说明；
  2. 确认根目录 `flutter analyze` + `flutter test` 与 `example/` `flutter analyze` 全绿；
  3. 单独提交版本 commit：`chore(release): bump version to X.Y.Z`；
  4. 创建附注标签 `git tag -a vX.Y.Z -m "..."` 并按用户指令推送分支与对应 tag。
- **边界约束**：
  - 纯问答、只读调研、或用户明确要求“先看方案/暂不提交”时不执行提交；
  - 严禁盲目 `git add -A` 混入工作区无关变更或临时/忽略产物；
  - 未经用户明确要求，不执行 `git push` 或推送标签。

## 8. 长会话上下文管理
- 单个阶段性里程碑（如完成一个新组件族、光学排障发版或下游接入验收）并提交 Git 后，提醒用户可按需使用 `/compact` 压缩历史或新开会话承接后续独立任务，避免跨阶段历史持续挤占上下文窗口。
