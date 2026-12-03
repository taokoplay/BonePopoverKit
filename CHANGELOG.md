# 更新日志

本文件记录各版本的功能调整、修复与升级影响。完整接入方式见 [使用说明](Docs/UsageGuide.md)，旧调用替换方式见 [迁移指南](Docs/Migration.md#action-sheet-migration)。

<a id="v0.6.0"></a>

## v0.6.0 — 2026-12-03

### 破坏性变更

- `PopoverConfiguration.presentationScope` 的默认值从 `.page` 改为 `.window`：内置确认框、输入框、抽屉、操作列表与 Toast 关闭穿透后，`show(from:)` 都在源业务窗口之上展示，覆盖导航栏与标签栏，点击它们只收起弹层，不再触发返回、搜索或切换标签。默认 `presentationScope` 现在与「弹窗必须是模态的」这一常见预期一致，不再需要逐处手动开启。
- 需要保留旧行为的场景显式设置 `.page`：内容页 `additionalSafeAreaInsets` 参与布局的页面、希望在弹层显示期间继续操作导航栏/标签栏的浮层、以及依赖内容页视图层级快照的业务。

### 新增与调整

- 新增公开的 `PopoverCircleButton`（`UIButton` 子类）：与操作列表/抽屉头部按钮共用一套圆形外观——iOS 26+ 液态玻璃胶囊、早期系统标题色 8% 圆底、内置 13 点 semibold 向下箭头并比居中位置低 1.5 点。`PopoverCircleButton(closeButtonStyle:)` 直接得到带 `drawer-close` 标识和「关闭」辅助功能标签的关闭按钮；`.title(_:)` 得到同款文字胶囊；`applyStyle(_:style:title:image:)` 可套到已有的 `UIButton` 上。`BoneDrawerSheetView.closeButton` / `trailingButton` 的类型同步改为 `PopoverCircleButton`（仍是 `UIButton`，旧调用不受影响）。`contentStyle` 新增只读的 `effectiveCloseButtonSize`，供自定义表头按实际命中区边长约束按钮。
- 操作列表/抽屉关闭按钮的向下箭头从 12 点 medium 改为 13 点 semibold，并比几何中心下移 1.5 点；命中区仍是 `closeButtonSize`（默认 40 点），业务替换的 `closeButtonImage` 保持自身形状与居中位置。
- 穿透弹层（`allowsEventPenetration = true`，如 Toast）始终挂载在内容页，导航栏与标签栏在显示期间保持可操作；关闭穿透后同一实例恢复窗口级展示。
- 窗口默认由 `.takeAndRestore` 接管 key，关闭时恢复业务 key Window 与原输入焦点；`.menu` 预设与 `BoneMenuView` 仍用 `.preserveCurrent`，不抢输入。

### 升级提示

- 页面模式不再暂停导航返回手势（窗口在屏幕边缘就挡住触摸）；需要旧手势行为请显式使用 `.page`。
- 窗口级展示会使弹层短暂成为 Scene 的 key Window（默认 `.takeAndRestore`）。读取 key Window 做全局判断的业务代码需要改用 `configuration.window.keyPolicy = .preserveCurrent`，或改用本 SDK 的 `show(from:)` 返回值判断展示结果。
- 控制器层级跟着展示范围走：窗口级下 `popover.parent` 是弹窗窗口的根控制器，`popover.navigationController` 默认 `nil`。需要从弹层 push 页面时，在展示前设 `configuration.window.container = .navigation`，或调用 `show(isNav: true)`；用 `.page` 则保留原来的页面层级。
- 底部抽屉与 Toast 的布局参照从内容页安全区改为窗口安全区：底部安全区不再等于标签栏高度，抽屉会覆盖标签栏。

<a id="v0.5.1"></a>

## v0.5.1 — 2026-12-02

### 新增与调整

- `BoneMenuView.makeNavigationMenu(items:)` 的可用版本从 iOS 26 降到 iOS 16：它只依赖 `UIMenu` / `UIAction` / `.keepsMenuPresented`，这些都随按钮菜单在 iOS 16 引入。现在可以直接传给 BoneShellKit 0.15 的 `NavigationAction.menuProvider`，供最低版本低于 iOS 26 的 App 使用。iOS 26 的玻璃外观与展开形变仍由系统在该版本上自动提供；`installSystemMenu(on:)` 保持 iOS 26。

### 验证

- 核心回归 133 项中 132 通过，唯一失败仍是已记录的居中 Toast 图文间距基线；Swift 6 / iOS 15 类型检查通过。

<a id="v0.5.0"></a>

## v0.5.0 — 2026-12-02

### 新增与调整

- 新增 `BoneMenuView.installSystemMenu(on:items:)`：把同一组菜单项挂到任意 `UIButton`，轻点由 UIKit 展开系统原生菜单，覆盖标准导航栏之外的自绘导航按钮、工具栏与内容按钮。菜单项、分组、选中、禁用和 `dismissesPopover` 映射与 `makeNavigationMenu` 一致。
- 自绘面板保持不变，仍是需要控制宽度、材质、圆角和动画时的入口；两条路径共用 `Item` 数据，便于按系统版本切换。

### 验证

- 核心回归 132 项中 131 通过，唯一失败仍是已记录的居中 Toast 图文间距基线。
- 窗口托管测试 30 项执行、1 项跳过、0 失败；菜单 Demo UI **9/9** 通过（新增内容按钮原生菜单用例）。
- 漂亮书真机 iPhone 13 Pro / iOS 26.5 用同一入口把书架「更多」切到系统菜单，`HomeMoreMenuUITests` **2/2** 通过。


<a id="v0.4.1"></a>

## v0.4.1 — 2026-12-02

### 新增与调整

- `.morph` 动画改为真正的「从来源控件长出」：先给出一块与面板同材质、按钮尺寸的胶囊玻璃，再长到面板尺寸，行内容在玻璃接近最终尺寸后才淡入；关闭时同一块玻璃缩回按钮。iOS 26 液态玻璃菜单因此有了接近系统的展开观感，而不是原地缩放。
- `PopoverAnimation` 新增 `morphsFromAnchor`；没有 `layout.anchorRect` 时仍回退到以锚点为中心的面板缩放。

### 修复

- 玻璃菜单在浅色页面上看起来像普通白色卡片：现在展开过程由玻璃本体的形状变化承担，浅色背景下也能看出菜单从按钮长出。

<a id="v0.4.0"></a>

## v0.4.0 — 2026-12-02

### 新增与调整

- 新增 `PopoverAppearance.interactiveLiquidGlass`（默认 `true`）：iOS 26 的 `UIGlassEffect` 现在开启 `isInteractive`，玻璃会随按压形变、光泽跟随手指流动。之前只设置了材质与染色，玻璃是静态的。
- 新增 `PopoverAnimation.morph(_:duration:dampingRatio:)`：从 `layout.anchorRect` 中心放大展开、收回，接近系统玻璃菜单「从按钮长出来」的观感。`.menu` 预设与 `BoneMenuView` 默认改用它（0.6、0.28 秒、阻尼 0.86），替代几乎看不出动画的 0.96 缩放。
- 新增 `PopoverConfiguration.presentationScope`（`.page` / `.window`）。`.window` 在源业务窗口中展示非穿透弹层，覆盖导航栏、标签栏；点击外部只收起弹层，不再触发返回、搜索或切换标签。`BoneMenuView` 与 `.menu` 预设默认 `.window` 并保留当前 key Window。

### 升级提示

- `presentationScope` 默认仍是 `.page`，页面内弹层行为不变；需要堵住导航栏/标签栏点击时逐处改为 `.window`，或直接改用 `BoneMenuView`。
- `.menu` 预设的默认动画从 `.scale(0.96, 0.18)` 变为 `.morph(0.6, 0.28)`；依赖原动画数值的代码需要显式设置 `configuration.animation`。

### 修复

- `BoneMenuView.show(from:)` 的展示范围覆盖业务窗口的导航栏和标签栏，点击它们只收起菜单。

### 验证

- iPhone 17 Pro / iOS 26 核心回归 **131 项中 130 通过**，唯一失败为已记录的居中 Toast 图文间距基线。
- 窗口托管测试 **30 项执行、1 项跳过、0 失败**；菜单 Demo UI **8/8 通过**；Swift 6 / iOS 15 部署目标类型检查通过。
- 动画分帧检查见 [交互动画与展示范围验证记录](Docs/Validation.md#glass-motion-scope)。

使用方式见 [菜单说明](Docs/UsageGuide.md#menu) 与 [展示范围](Docs/UsageGuide.md#outside-touch)。

<a id="v0.3.0"></a>

## v0.3.0 — 2026-12-01

### 新增与调整

- 新增 `BoneMenuView.Item` 和 `setItems(_:)`，让自绘菜单和原生导航菜单复用分组、图标、状态与业务回调。
- 新增 `makeNavigationMenu(items:)`。iOS 26+ 的系统玻璃导航按钮直接展开原生菜单，点外部收起。菜单每次展开时读取最新状态。
- Demo 场景 23 增加导航栏「更多操作」。旧系统使用同一组操作的锚点菜单，点击外部即可收起。

使用方式见 [菜单说明](Docs/UsageGuide.md#menu)。

<a id="v0.2.0"></a>

## v0.2.0 — 2026-11-18

### 新增与调整

- 新增 `BoneMenuView` 按钮旁菜单：图标、同名分组、选中态、禁用项、强调色和危险操作；默认先关闭再回调，也可保持菜单即时更新状态。
- 新增 `.menu` 配置、`.anchored` 位置与 `anchorRect` / `anchorSpacing`。优先向下、空间不足翻上，横向跟随 RTL，并避让安全区、键盘和折叠保留区域；长菜单内部滚动。
- 菜单来源支持整个视图或局部矩形，在宿主布局时重新转换坐标，可用于页面和同一 Scene 的独立 Window。行字体和内边距使用 `contentStyle`，支持 Dynamic Type 与多行文字。
- Demo 新增场景 23“按钮旁菜单”，提供顶部/底部来源、收藏即时切换、禁用项、分享/删除、材质切换和 24 项长菜单。

### 升级提示

- `PopoverPlacement` 新增 `.anchored`；业务若穷举该枚举，需要在 switch 中处理新位置。

### 验证

- iPhone Duo / iOS 27.1 核心回归 **130/130**，iPhone 17 Pro / iOS 26 Demo UI 定向回归 **8/8**，菜单独立 Window 托管测试 **1/1**。
- Swift 6 / iOS 15 部署目标 SDK 模块与菜单公开 API 外部调用类型检查通过；新版 Demo 已完成真机构建、安装与启动。

使用方式见 [菜单说明](Docs/UsageGuide.md#menu)，详细范围见 [菜单验证记录](Docs/Validation.md#menu)。

<a id="v0.1.0"></a>

## v0.1.0 — 2026-11-14

### 不兼容变更

- 默认底部操作列表统一使用基于 `UITableView` 的 `BoneDrawerSheetView`。删除 `BoneActionSheetView`、`PopoverAction` 及旧渲染器，不提供兼容别名。
- 旧 `actions` / `addAction`、返回 `UIButton` 的 `addButton` 和 `actionButtons` 改为逐行调用 `addButton(text:...)`。新方法返回 `Void`，辅助功能标识通过 `accessibilityIdentifier:` 参数传入。
- 操作列表默认没有底部取消行，使用左侧关闭箭头。旧操作列表的 `cancelButton` / `cancelTitle` 需迁移到 `closeButton` / `showsCloseButton` / `closeAccessibilityLabel`；Alert 自身的取消按钮与文案入口保留。
- 操作列表行字体、行高及间距通过 `sheetConfig` 设置；`contentStyle.buttonFont` / `buttonSpacing` / `buttonLayout` 继续用于 Alert。标题、说明及关闭按钮样式使用 `contentStyle`。

### 新增与调整

- `BoneDrawerSheetView(title:message:)` 支持可选说明文字；普通动作支持图标、`.destructive` 红色样式和自定义行标识。普通行默认关闭并移除后回调，`dismissesPopover: false` 立即回调并保持打开。
- 单选、多选、同分区拖动和固定高度滚动均为同一组件的变体。选择结果通过 `showsConfirmButton = true` 与 `selectAction` 提交；右侧按钮默认隐藏，`onTrailingButtonTap` 可接管其行为。
- 面板使用 `systemGroupedBackground`，行背景使用 `secondarySystemGroupedBackground`，浅色下为灰底白行，深色随系统分组颜色调整；保留顶部抓手和左侧向下箭头。标题为 17 点 semibold，说明 14 点，关闭按钮 40 × 40 点；表头左右留白 16 点、标题上下最小留白 10 点、列表间距 16 点，行字体 16 点粗体、行高 55 点。
- 长列表默认使用 500 点列表高度上限并内部滚动；`maximumListHeight` 的有效下限为 120 点。列表自行滚动，默认关闭外层 `scrollsOverflow`。
- 玻璃遮罩与压暗程度独立配置：开启 `showsBackdrop` 与 `appearance.backdropGlass` 后，可通过 `backdropOpacity = 0` 只虚化背景，或提高不透明度叠加压暗。默认不开启玻璃遮罩，系统降低透明度设置仍生效。
- Demo 保留 23 个场景编号。默认操作列表、实时字体/行高/间距、玻璃遮罩和选择/排序/滚动变体均使用统一组件。

### 修复

- 贴底弹层的面板材质延伸至底部安全区，消除底部白边，内容继续避让安全区；正值底部外边距及键盘、保留区域的避让仍生效。
- `show(from:)` 收到导航或标签容器时选择当前内容页挂载，避免把 Toast 加入导航返回栈并在右滑时出现黑屏。页面模式覆盖内容页；需要覆盖导航栏、标签栏及整个业务窗口时使用 `show(over:)` 或 `show(in:)`。
- 首次加载操作列表时应用标题与说明样式。关闭按钮改尺寸后保持表头垂直居中，不对称内容边距不会推偏居中标题。

### 升级与验证

升级前先按 [操作列表迁移表](Docs/Migration.md#action-sheet-migration) 替换已删除的 API，再核对 [当前参数与默认值](Docs/UsageGuide.md#action-sheet)。玻璃遮罩示例见 [使用说明](Docs/UsageGuide.md#backdrop-glass)。

最近一次实现变更已完成以下检查，本次文档整理没有重跑运行时测试：

| 检查 | 结果 |
| --- | --- |
| iPhone Duo / iOS 27.1 核心回归 | 108/108 通过 |
| iPhone 17 Pro / iOS 26 Demo UI 回归 | 14/14 通过 |
| 表头修正后的布局与玻璃遮罩定向复测 | 5/5 通过，与上述 UI 用例存在重叠 |
| 真机 Demo 构建 | 通过 |

UI 中的排序变体只验证分区打开与行展示，未执行真实拖动手势。完整执行范围、历史失败与复测、真机安装状态见 [验证记录](Docs/Validation.md#unified-operation-list)。
