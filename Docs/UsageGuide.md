# BonePopoverKit 使用说明

本文介绍 BonePopoverKit 的安装、内置弹窗、自定义内容与参数配置。首次接入可以先看第 1～3 节，完整配置字段见第 13 节。

BonePopoverKit 是基于 UIKit 的独立弹窗组件，通过 Swift Package 集成，最低部署版本为 iOS 15，无第三方依赖。提供可继承的 `BonePopoverView` 与内容容器 `baseView`，支持页面内展示、独立 Window 和导航。

参数表统一采用“字段、名称、默认值、说明”，每个字段单独一行。样式、材质外观、布局、动画、窗口与交互分别配置，默认值和生效范围在对应表格中说明。

底部操作列表当前统一使用 `BoneDrawerSheetView`，旧 `BoneActionSheetView` / `PopoverAction` 已删除。升级已有调用请先看 [操作列表迁移表](Migration.md#action-sheet-migration)，最近版本的功能调整见 [更新日志](../CHANGELOG.md#v0.5.0)。

`BoneMenuView`、`.menu` 配置与 `.anchored` 位置随 `v0.2.0` 发布。`v0.3.0` 新增共享菜单项与 iOS 26 原生导航菜单；`v0.4.0` 新增玻璃交互与 `presentationScope`；`v0.4.1` 让菜单玻璃从按钮长出来；`v0.5.0` 新增可挂到任意按钮的系统原生菜单入口。

## 目录

- [1. 环境与安装](#installation)
- [2. 快速开始与展示宿主](#quick-start)
- [3. 内置确认框、输入框、操作列表、Toast 与菜单](#presets)
  - [3.3 操作列表](#action-sheet)
  - [3.4 选择、排序与固定高度滚动](#sheet-variants)
  - [3.5 Toast 提示](#toast)
  - [3.6 按钮旁菜单](#menu)
- [4. 字体、对齐与内容间距](#titles)
- [5. 外观与液态玻璃](#appearance)
- [6. 弹窗位置与尺寸](#layout)
- [7. 背景、外部点击和触摸穿透](#outside-touch)
  - [7.4 玻璃遮罩与不透明度](#backdrop-glass)
- [8. 多方向滑动关闭](#swipe)
- [9. 动画](#animation)
- [10. 回调、关闭拦截与状态](#lifecycle)
- [11. 自定义内容与子类](#extension)
- [12. 键盘、长内容与 Duo 适配](#adaptation)
- [13. 配置速查](#reference)
- [14. Demo、迁移与常见问题](#faq)

<a id="installation"></a>

## 1. 环境与安装

| 项目 | 要求或行为 |
| --- | --- |
| 最低部署版本 | iOS 15.0 |
| 包名 / product / import 名称 | `BonePopoverKit` |
| Package tools version | 5.9 |
| 第三方依赖 | 无 |
| UI 框架 | UIKit |
| 调用线程 | UI 操作和配置在主线程 / `MainActor` 执行 |
| 原生液态玻璃 | 使用包含对应 API 的新 SDK 和编译器构建，运行于 iOS 26+ |
| Duo 折叠 / 摄像头保留区域 | 使用 Xcode 27.1 / Swift 6.4 构建，运行于 iOS 27.1+ |

Xcode 中选择 **File → Add Package Dependencies**，输入 `https://github.com/taokoplay/BonePopoverKit.git`，选择 **Up to Next Minor Version**、最低版本 `0.5.0`，再给 App target 添加 `BonePopoverKit` library product。

其他 Swift Package 可使用 `.package(url: "https://github.com/taokoplay/BonePopoverKit.git", .upToNextMinor(from: "0.5.0"))`，并为调用组件的 target 添加同名 product。本地开发可用 Add Local 选择组件目录，或使用 `.package(path: "../BonePopoverKit")`。需要跟随开发分支时使用 `.package(url: "https://github.com/taokoplay/BonePopoverKit.git", branch: "main")`。

业务文件导入：

```swift
import UIKit
import BonePopoverKit
```

最低部署版本与构建 SDK 是两个概念：App 可以用新 Xcode 构建并保持 iOS 15 部署目标，运行时再按系统版本选择材质和适配能力。独立旧 Xcode 的编译回退路径尚未单独验证，具体执行范围见 [验证记录](Validation.md)。

<a id="quick-start"></a>

## 2. 快速开始与展示宿主

下面是一个完整的确认框示例：

```swift
@MainActor
func showSaveConfirmation(from presenter: UIViewController) {
    let alert = BoneAlertView(
        title: "保存更改",
        message: "将当前配置保存到项目？"
    ) {
        // 此时弹窗已移除，可继续保存或展示下一层界面。
        print("用户确认保存")
    }
    alert.configuration.appearance = .liquidGlass
    alert.titleAlignment = .center
    let shown = alert.show(from: presenter)
    if !shown {
        // 宿主尚未上屏、实例已展示等情况，按业务需要处理。
        print("本次未展示弹窗")
    }
}
```

从已显示的页面调用 `showSaveConfirmation(from: self)`。不要在页面尚未进入窗口时调用展示方法。

以下章节的短代码片段默认在主线程执行，其中 `presenter` 表示已在窗口中显示的 `UIViewController`；每段示例创建自己的弹窗实例。

| 展示方式 | 适用场景 |
| --- | --- |
| `show(from: presenter, animated: true)` | 默认覆盖整个业务窗口（含导航栏、标签栏）；`presentationScope = .page` 时只挂到当前内容页 |
| `show(over: sourceWindow, animated: true)` | 独立 Window，绑定明确的源窗口及所属 Scene |
| `show(in: scene, animated: true)` | 独立 Window，从明确的 Scene 选择有效业务宿主 |
| `show()` | 独立 Window，仅当恰好一个前台活动 Scene 时自动选择上下文 |
| `show(isNav: true)` | 自动选择唯一前台 Scene，创建带 UIKit 导航容器的独立 Window |

展示方法返回 `Bool`。同一实例已经展示、已有父控制器、正在被其他方式呈现、宿主未上屏或场景不明确时，不应继续假定展示成功。

**默认覆盖整个业务窗口。** 非穿透弹层的 `show(from:)` 以当前内容页的 view 定位来源，但改在源业务窗口之上新建透明窗口展示，因此覆盖导航栏与标签栏，点击它们只收起弹层。需要只覆盖内容页、保留导航栏与标签栏交互时显式设置 `configuration.presentationScope = .page`；穿透弹层（Toast）始终是页面级。也可以直接用 `show(over: sourceWindow)` / `show(in: scene)` 绑定明确窗口。显式窗口展示的创建选项保存在 `configuration.window`。层级、输入与多 Scene 规则见 [独立 Window 模式](WindowPresentation.md)。

关闭使用 `hidden(_:)` 或 `dismissPopover(...)`，不要用系统的 `dismiss(animated:)` 代替：

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.show(from: presenter)
popover.hidden {
    print("关闭动画完成，视图和控制器已移除")
}
```

上例展示后立即调用关闭，仅用于说明方法关系；正常业务应在按钮、任务完成或其他适当时机关闭。

<a id="presets"></a>

## 3. 内置确认框、输入框、操作列表、Toast 与菜单

### 3.1 确认框

使用 `BoneAlertView(title:message:callback:)`。内置确认与取消按钮，确认回调在关闭并移除后执行；取消不会执行确认回调。

确认框和输入框默认使用**等宽横排**：在中文等从左到右的环境中，取消在左、确认在右，按钮间距 12 点。默认 `.automatic` 会在按钮标题放不下或启用辅助功能大字号时改为竖排；竖排保持确认在上、取消在下，避免文字截断。

```swift
let alert = BoneAlertView(title: "保存设置", message: "确认保存当前设置？") {}
alert.buttonLayout = .automatic // 默认；也可指定 .horizontal 或 .vertical
alert.show(from: presenter)
```

| `buttonLayout` | 行为 |
| --- | --- |
| `.automatic` | 默认横排，窄空间、长按钮文案或辅助功能大字号时自动竖排 |
| `.horizontal` | 明确要求左右等宽排列 |
| `.vertical` | 明确要求上下等宽排列，确认在上、取消在下 |

布局属性可在显示前或显示期间修改，会自动请求重新测量。若在显示期间直接修改按钮标题，调用 `invalidatePopoverLayout()` 重新检查文案所需宽度。`buttonLayout` 是 `configuration.contentStyle.buttonLayout` 的便利入口；整份替换 `configuration` 会同时替换它，先选配置预设再定制内容样式。操作列表使用 UITableView 行，布局由 `sheetConfig` 控制。

字体、颜色、对齐和间距统一通过 `configuration.contentStyle` 定制，详见第 4 节。`titleLabel`、`messageLabel`、`confirmButton`、`cancelButton` 继续公开，便于修改文本、图标、辅助功能等 UIKit 属性。按钮使用 `UIButton.Configuration`，例如在加载视图后修改标题：

```swift
let alert = BoneAlertView(title: "退出编辑", message: "保存当前修改后退出？") {
    print("确认退出")
}
alert.loadViewIfNeeded()
alert.confirmButton.configuration?.title = "保存并退出"
alert.cancelButton.configuration?.title = "继续编辑"
alert.show(from: presenter)
```

### 3.2 单字段输入框

使用 `BoneAlertView(title:placeholder:callback:)`，回调返回输入文本。

```swift
let input = BoneAlertView(title: "项目名称", placeholder: "输入名称") { text in
    print("新名称：\(text)")
}
input.text = "我的项目"
input.keyboardType = .default
input.textField.isSecureTextEntry = false
input.titleAlignment = .left
input.show(from: presenter)
```

输入框显示后会自动尝试获取焦点，默认开启键盘避让。与确认框不同，**输入框默认禁止点外部关闭**，避免误触丢失输入；需要时可显式设置 `input.configuration.dismissOnBackdropTap = true`。

`textField` 是公开的 `UITextField`，可直接设置密码输入、自动填充、文本内容类型和其他 UIKit 属性。

<a id="action-sheet"></a>

### 3.3 操作列表

底部操作列表统一使用 `BoneDrawerSheetView(title:message:)`，列表本体为 `UITableView(style: .grouped)`。普通动作、单选、多选、拖动排序和固定高度滚动都通过这一组件配置；选择与排序见第 3.4 节。

```swift
let sheet = BoneDrawerSheetView(title: "项目操作", message: "选择要执行的操作")
sheet.addButton(text: "分享", icon: UIImage(systemName: "square.and.arrow.up"),
                accessibilityIdentifier: "sheet-share") {
    print("执行分享")
}
sheet.addButton(text: "刷新状态", dismissesPopover: false) {
    print("刷新后继续保留弹窗")
}
sheet.addButton(text: "删除", style: .destructive) {
    print("执行删除业务")
}
sheet.show(from: presenter)
```

`init(title: String, message: String? = nil)` 只设置标题与可选说明，多行正文通过 `message` 传入。逐行调用 `addButton` 添加动作，**返回值为 `Void`**；行是表格 cell，辅助功能标识直接通过 `accessibilityIdentifier` 参数设置。

| `addButton` 参数 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `text: String` | 行标题 | 必传 | 显示的文字。 |
| `value: String` | 业务值 | `""` | 选择提交时与 text 一起回传。 |
| `icon: UIImage?` | 行首图标 | `nil` | 不传时不占图标位置。 |
| `style: ButtonStyle` | 文字样式 | `.default` | `.default` 普通色、`.highlight` 强调色、`.destructive` 红色；不会自动执行删除或增加二次确认。 |
| `inSection: SectionType` | 分区 | `.normal("")` | 普通动作，或第 3.4 节的选择、排序分区。 |
| `dismissesPopover: Bool` | 普通行执行前关闭 | `true` | 普通行先关闭再执行 callback；false 时立即执行并保留面板。选择型分区仍通过确定按钮提交。 |
| `accessibilityIdentifier: String?` | 行辅助功能标识 | `nil` | 未设置时使用 `drawer-row-分区-行`；不用获取 UIButton 再赋值。 |
| `callback: (() -> Void)?` | 普通行业务回调 | `nil` | 触发时机由 dismissesPopover 控制；选择型结果通过 selectAction 获取。 |

默认不附加取消行。左侧向下箭头关闭按钮默认显示（`showsCloseButton = true`），辅助功能标识为 `drawer-close`，命中区默认 40 × 40 点；默认内容边距下距面板左边 16 点。`showsCloseButton = false` 可隐藏；公开的 `titleLabel`、`messageLabel`、`closeButton` 可用于设置 UIKit 属性，`closeButton` 与 `trailingButton` 都是公开的 `PopoverCircleButton`。标题默认居中，可通过 `titleAlignment` 修改；关闭按钮图标、大小与颜色使用 `contentStyle.closeButtonImage` / `closeButtonSize` / `titleColor`，辅助功能标签使用 `closeAccessibilityLabel`（默认“关闭”）。

自定义 `BonePopoverView` 子类自建表头时可直接复用同一个按钮类，外观、玻璃路径与内边距与内置关闭按钮完全一致；`BoneDrawerSheetView` 已公开的 `closeButton` / `trailingButton` 也是这个类型：

```swift
final class ReaderSheet: BonePopoverView {
    private let closeButton = PopoverCircleButton()
    private var closeSizeConstraints: [NSLayoutConstraint] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        configuration = .bottomSheet
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        baseView.addSubview(closeButton)
        // 尺寸约束只建一次，样式变化时改 constant，避免重复叠加。
        closeSizeConstraints = [
            closeButton.widthAnchor.constraint(equalToConstant: 40),
            closeButton.heightAnchor.constraint(equalToConstant: 40)
        ]
        NSLayoutConstraint.activate(closeSizeConstraints)
        closeButton.addAction(UIAction { [weak self] _ in self?.hidden() }, for: .touchUpInside)
    }

    override func applyContentStyle() {
        // 跟随面板样式：图标、颜色、尺寸都来自 contentStyle。
        closeButton.contentStyle = configuration.contentStyle
        let side = configuration.contentStyle.effectiveCloseButtonSize
        for constraint in closeSizeConstraints { constraint.constant = side }
    }
}

// 自带 drawer-close 标识与「关闭」辅助功能标签的独立按钮。
let close = PopoverCircleButton(closeButtonStyle: configuration.contentStyle)
close.addAction(UIAction { [weak self] _ in self?.hidden() }, for: .touchUpInside)
```

`PopoverCircleButton` 不强制尺寸，用 `contentStyle.effectiveCloseButtonSize`（默认 40 点，非法值已回退）自行约束；传 `.title("确定")` 得到文字胶囊，传 `.icon(image)` 时业务图标保持居中，不套用内置箭头 1.5 点的下移。已有的 `UIButton` 可用 `PopoverCircleButton.applyStyle(_:style:title:image:)` 套同一套外观。

右侧按钮**默认隐藏**，加入选择型分区也不会自动显示。设置 `showsConfirmButton = true` 后，默认点击提交 `selectAction` 并关闭；`confirmTitle` 默认“确定”。`trailingButton` 可改文案或图标，`onTrailingButtonTap` 可完全接管点击，接管后按钮显示且不执行默认提交与关闭。左右按钮共用圆圈/玻璃外观，高度跟随 `contentStyle.closeButtonSize`；确认文字为 14 点 semibold，文字按钮宽度随文案调整，最小宽度为 `closeButtonSize + 8`。

面板默认纯色 `systemGroupedBackground`，行背景为 `secondarySystemGroupedBackground`；顶部两角 16 点、无阴影、无背景遮罩，显示顶部抓手，0.15 秒底部滑入。贴底时，面板材质延伸并铺满底部安全区，列表和按钮仍在安全区上沿结束；设置正值底部外边距或避让键盘、保留区时，保留对应留白。

标题、说明与关闭按钮使用 `configuration.contentStyle`：默认标题为 17 点 semibold、居中，说明为 14 点，`contentInsets` 为 top 0、leading 0、bottom 20、trailing 0。表头左右留白、标题上下留白、到列表的间距及行样式通过 `sheetConfig` 配置；`buttonFont` / `buttonSpacing` / `buttonLayout` 等 Alert 按钮字段不控制表格行。

有说明文字时，`contentStyle.titleToContentSpacing` 控制“标题行底部 → 说明”的间距，`sheetConfig.listTopSpacing` 控制“说明 → 列表”的间距；标题行自身还包含上下留白。无说明文字时，`listTopSpacing` 直接控制“标题行底部 → 列表”的间距。

| `sheetConfig` 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `openSectionTitle` | 显示分区标题 | `false` | 开启后显示后续非空分区的标题，首分区不占标题位。 |
| `sectionHeight` | 分区间距 | 10 点 | 从第二个分区起，不显示标题或标题为空时的留白；开启非空标题时标题行固定为 35 点。 |
| `fontSize` | 行字体 | `.boldSystemFont(ofSize: 16)` | 类型为 UIFont，控制表格行文字。 |
| `cellHeight` | 行高 | 55 点 | 固定行高，不使用估算行高。 |
| `highlightColor` | 强调色 | `.tintColor` | 强调文字、勾选与默认图标颜色。 |
| `textAlignment` | 行文字对齐 | `.left` | 不影响表头标题对齐。 |
| `cellBackgroundColor` | 行背景 | `.secondarySystemGroupedBackground` | 与 appearance.backgroundColor 控制的面板底色独立。 |
| `cellCornerRadius` | 分组行圆角 | 10 点 | 首尾行的分组背景圆角。 |
| `horizontalInset` | 行背景水平留白 | 16 点 | 行背景距面板边缘的距离。 |
| `cellSeparatorColor` | 行分隔线颜色 | `.separator` | 使用自绘行间分隔线；系统分隔线关闭。 |
| `cellIconSize` | 图标边长 | 32 点 | 仅有 icon 时占位。 |
| `cellIconCornerRadius` | 图标圆角 | 9 点 | 图标区域的圆角。 |
| `cellIconBackgroundColor` | 图标底色 | `nil` | 默认不画底板。 |
| `cellIconTint` | 图标颜色 | `nil` | nil 时跟随 highlightColor。 |
| `cellIconSpacing` | 图标文字间距 | 12 点 | 带图标行的分隔线从文字起点缩进。 |
| `headerInset` | 表头左右留白 | 16 点 | 标题、说明及两侧按钮相对内容区的额外水平留白；居中标题始终以面板中心为准。 |
| `headerTopSpacing` | 标题上下最小留白 | 10 点 | 标题在表头内垂直居中；关闭按钮较高时，实际留白可大于此值。 |
| `listTopSpacing` | 到列表的间距 | 16 点 | 标题行或说明下方到列表的距离。 |
| `maximumListHeight` | 列表高度上限 | 500 点 | 超出后列表内部滚动；有效上限至少为 120 点，短列表仍按内容收缩。 |

旧 `BoneActionSheetView`、`PopoverAction` 已删除，不提供兼容 alias。旧 `actions` / `addAction`、返回 UIButton 的 `addButton`、`actionButtons` / `cancelButton` / `cancelTitle` 均需迁移，不能仅替换类名；具体映射见[操作列表迁移](Migration.md#action-sheet-migration)。Alert 自身的取消按钮与 `alert.cancelTitle` 保留。

<a id="34-抽屉式列表"></a>
<a id="sheet-variants"></a>

### 3.4 选择、排序与固定高度滚动

本节继续使用 `BoneDrawerSheetView`。分区标题相同即归入同一分区，同一标题应使用相同分区类型；单选、多选的 Bool 只决定新行的初始选中状态。

| `SectionType` | 点击与提交行为 |
| --- | --- |
| `.normal("标题")` | 点行按 dismissesPopover 决定先关闭再回调，或即时回调保持面板；默认分区为 `.normal("")`。 |
| `.singleSelect("标题", selected)` | 分区内单选，点行仅更新选中状态。 |
| `.multipleSelect("标题", selected)` | 分区内多选，点行切换选中状态。 |
| `.drag("标题")` | 仅同分区拖动排序，提交该分区按当前顺序排列的全部行。 |

选择、排序型分区通过 `showsConfirmButton = true` 与 `selectAction` 统一提交，回调类型为 `[(text: String, value: String)]`。点击确定后关闭并回传结果，点左侧关闭按钮不会提交。需要“点一行立即执行”的用法时，使用 `.normal` 行的 `callback`。

```swift
let sheet = BoneDrawerSheetView(title: "阅读设置", message: "选择偏好并调整显示顺序")
sheet.addButton(text: "平移", value: "0", inSection: .singleSelect("翻页", true))
sheet.addButton(text: "仿真", value: "1", inSection: .singleSelect("翻页", false))
sheet.addButton(text: "浅色", value: "light", inSection: .multipleSelect("主题", false))
sheet.addButton(text: "深色", value: "dark", inSection: .multipleSelect("主题", false))
sheet.addButton(text: "书架", value: "shelf", inSection: .drag("显示顺序"))
sheet.addButton(text: "书签", value: "bookmarks", inSection: .drag("显示顺序"))
sheet.sheetConfig.openSectionTitle = true
sheet.showsConfirmButton = true
sheet.selectAction { selections in
    print(selections) // 单选、多选的选中项，以及按当前顺序排列的拖动项
}
sheet.show(from: presenter)
```

固定高度滚动也使用这一组件。列表按“行数 × cellHeight + 分区间距”计算高度；长列表超过 `maximumListHeight` 后固定在该上限并内部滚动，短列表仍按内容收缩。设置的上限小于 120 点时按 120 点处理；它只限制列表区域，整体面板还包含抓手、表头、说明和内容内边距。下面的 30 行使用 280 点列表区域：

```swift
let sheet = BoneDrawerSheetView(title: "全部操作", message: "向上滚动查看更多")
sheet.sheetConfig.maximumListHeight = 280
for index in 1...30 {
    sheet.addButton(text: "操作 \(index)", value: "\(index)") {
        print("执行操作 \(index)")
    }
}
sheet.show(from: presenter)
```

组件默认设置 `configuration.scrollsOverflow = false`，由 UITableView 负责滚动。运行期间调整 `sheetConfig.fontSize`、`cellHeight`、`headerTopSpacing`、`listTopSpacing` 等会刷新列表与布局；无需更换组件。

<a id="toast"></a>

### 3.5 Toast 提示

`BoneToastView` 支持顶部长条、底部长条和居中方块，以及成功、失败、提示、加载中四种类型。类型与布局独立组合；**四种类型均默认显示 2 秒，包括加载中**。默认无遮罩、允许外部触摸穿透，不会因点击底层页面自动消失。独立 Window 模式默认使用 `.preserveCurrent` 保留当前 key Window。

```swift
BoneToastView(message: "保存成功", type: .success, style: .top).show(from: presenter)
BoneToastView(message: "操作失败", type: .failure, style: .bottom, duration: 3).show(from: presenter)
BoneToastView(message: "有新消息", type: .info, style: .center).show(from: presenter)

let toast = BoneToastView(message: "正在加载", type: .loading, style: .center)
toast.configuration.appearance = .liquidGlass
toast.show(from: presenter)
```

每个实例独立显示和计时，不提供全局排队或自动替换。以上调用分别演示各自用法，业务中按需选择。`type: BoneToastView.ToastType` 支持：

| 类型 | 名称 | 默认指示器 | 默认自动关闭 |
| --- | --- | --- | --- |
| `.success` | 成功 | 绿色 `checkmark.circle.fill` | 2 秒 |
| `.failure` | 失败 | 红色 `xmark.circle.fill` | 2 秒 |
| `.info` | 提示 | 蓝色 `info.circle.fill` | 2 秒 |
| `.loading` | 加载中 | 原生 UIActivityIndicatorView | 2 秒 |

显示期间修改 `type` 会立即切换指示器，并按当前 `duration` 重新计时。进度圈在展示时开始动画，关闭、宿主移除或切换到非加载类型时停止；再次显示加载类型会恢复动画。

| `style` | 形态与尺寸 | 指示器位置 | 默认动画与拖拽 |
| --- | --- | --- | --- |
| `.top` | 顶部长条，填满可用宽度，最大 560 点，高度随内容 | 文字 leading 侧 | 从顶部滑入，可向上滑动关闭 |
| `.bottom` | 底部长条，填满可用宽度，最大 560 点，高度随内容 | 文字 leading 侧 | 从底部滑入，可向下滑动关闭 |
| `.center` | 居中方块，从 160 点起随内容增大，最大 280 × 280 点 | 文字上方 | 缩放淡入，默认禁止拖拽 |

三种布局都避让安全区、键盘及保留区域；小空间下继续缩小，超长内容在内部滚动，居中款仍保持方块轮廓。字体支持 Dynamic Type。默认毛玻璃材质，可像其他弹窗一样配置经典、液态玻璃或品牌色外观。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `type` | 提示类型 | `.info` | `.success` / `.failure` / `.info` / `.loading`，可在显示期间切换并重新计时。 |
| `style` | 布局样式 | `.bottom` | 初始化时确定，只读；`.top` / `.bottom` / `.center`。 |
| `message` | 提示文字 | 初始化时必传 | 显示期间修改自动重新测量。 |
| `image` | 自定义图标 | `nil` | 覆盖非加载类型的图标；nil 恢复类型默认图标。加载中仍显示进度圈，切回其他类型后恢复自定义图标。 |
| `duration` | 停留秒数 | `2` | 展示完成后计时，修改时重新计时；非正值或非有限值禁用自动关闭。对四种类型均生效。 |
| `messageLabel` | 文字控件 | UILabel | 字体、颜色、对齐由 contentStyle 刷新；更新文案请使用 message。辅助功能 value 表示当前类型。 |
| `imageView` | 图标控件 | UIImageView | 类型图标使用对应语义色，自定义图标使用正文颜色；加载中隐藏。 |
| `loadingIndicator` | 加载指示器 | UIActivityIndicatorView | 使用正文颜色；长条为 medium、方块为 large，组件自动管理动画。 |

Toast 使用 `configuration.contentStyle` 中的 `messageFont`（默认 16 点 medium）、`messageColor`（默认 `.label`）、`messageAlignment`（长条 `.natural`，方块 `.center`）、`contentInsets`（长条上下 16、leading/trailing 20；方块四边 24）、`titleToContentSpacing`（用作图文间距，默认 12）和 `adjustsFontForContentSizeCategory`。其他标题、按钮和输入字段不参与 Toast 布局。

需要持续加载时，显式传入 `duration: 0`；操作完成后更新文字、类型和停留时长：

```swift
let loading = BoneToastView(message: "正在加载", type: .loading, style: .center, duration: 0)
loading.show(from: presenter)

// 在主线程的操作完成回调中更新：
loading.message = "加载完成"
loading.type = .success
loading.duration = 2
```

也可以调用 `hidden()` / `dismissPopover()` 手动关闭。自动关闭与程序关闭均不经过 `shouldDismiss`。手动关闭、宿主移除和再次展示会取消旧计时，不占用调用方的 `onDidShow` / `notificationDismissComplete` 回调。子类覆盖生命周期和 `notificationHidden(type:)` 时需调用 super，以保留计时与进度圈管理。

沿用全部展示入口：`show(from:)`、`show(over:)`、`show(in:)`、`show()`；返回 Bool，展示失败不启动计时。无遮罩和穿透是 Toast 初始化时的默认配置，整份替换 `configuration` 会覆盖这些设置。默认穿透时使用 VoiceOver announcement 播报类型与提示文字，不切走当前辅助功能焦点。

<a id="menu"></a>

### 3.6 按钮旁菜单

`BoneMenuView` 用于从按钮或局部矩形附近展开紧凑操作。默认优先放在来源下方，下方放不下时尝试上方；两边都放不下时取较大一侧并限高，菜单内部滚动。横向默认对齐来源 leading 边，RTL 对齐相反一边，接近屏幕边缘时收回可用区内；键盘、安全区与折叠保留区域继续生效。

```swift
let menu = BoneMenuView(anchorView: moreButton)
menu.addItem(title: "分享", icon: UIImage(systemName: "square.and.arrow.up"),
             inSection: "项目操作") {
    print("菜单关闭后分享")
}
menu.addItem(title: "朗读", icon: UIImage(systemName: "speaker.wave.2"),
             isEnabled: false, inSection: "项目操作")
menu.addItem(title: "删除", icon: UIImage(systemName: "trash"), style: .destructive,
             inSection: "项目操作", accessibilityIdentifier: "menu-delete") {
    print("菜单关闭后删除")
}
menu.show(from: presenter)
```

`moreButton` 必须已在展示宿主的同一窗口或同一 Scene 内。组件在每次宿主布局时把来源视图坐标转换到当前宿主，也支持 `show(over: sourceWindow)` 独立 Window 展示。旋转、窗口尺寸变化时重新定位；业务主动移动来源控件后调用 `invalidatePopoverLayout()`。来源视图被弱引用，显示期间临时脱离窗口时保留最后一次有效位置，关闭后清除位置缓存。

只需从局部矩形展开时使用 `BoneMenuView(anchorRect: localRect, in: sourceView)`，矩形单位为来源视图的局部坐标。显示期间调用 `updateAnchorRect(newRect)` 更新；传入 `nil` 恢复使用来源视图的当前 `bounds`。

| `addItem` 参数 | 默认值 | 行为 |
| --- | --- | --- |
| `title` | 必填 | 支持多行文字，行高按实际字体测量 |
| `icon` | `nil` | 最大 22 × 22 点；原色图保留，其余图像按行颜色渲染 |
| `style` | `.default` | `.highlighted` 使用菜单 tint，`.destructive` 使用系统红色 |
| `isEnabled` | `true` | false 使用弱化文字、阻止点击及回调，并提供禁用辅助功能状态 |
| `isSelected` | `false` | 展示 checkmark 和选中辅助功能状态 |
| `inSection` | `nil` | 同名标题合并；nil 和空字符串为同一无标题组，保留首次出现的分组顺序 |
| `dismissesPopover` | `true` | 默认先关闭再回调；false 立即回调并保持菜单 |
| `accessibilityIdentifier` | `nil` | 默认 `menu-item-分区-行号`，也可指定业务标识 |
| `callback` | `nil` | 普通与危险操作共用相同的回调时机 |

`addItem` 返回 `Void`。选中态是宿主提供的显示状态，单选或多选规则由业务决定。即时切换使用 `dismissesPopover: false`，通过零基 `IndexPath` 更新；更新不存在的行会被忽略：

```swift
var selected = true
let menu = BoneMenuView(anchorView: moreButton)
menu.addItem(title: "收藏", icon: UIImage(systemName: "star"), isSelected: selected,
             dismissesPopover: false) { [weak menu] in
    selected.toggle()
    menu?.setItemSelected(selected, at: IndexPath(row: 0, section: 0))
}
menu.addItem(title: "朗读", isEnabled: false)
menu.show(from: presenter)
// 业务状态就绪时可启用第二项：
menu.setItemEnabled(true, at: IndexPath(row: 1, section: 0))
```

| 菜单默认配置 | 值 |
| --- | --- |
| 位置与来源间距 | `.anchored`，8 点 |
| 宽度 / 最大宽度 | `.fixed(260)` / 320 点；空间不足时缩小 |
| 高度 / 外边距 | `.content` / 四边 12 点 |
| 材质 / 圆角 | `.automatic` / 四角 14 点 |
| 自定义阴影 | opacity 0.16、radius 16、offset `(0, 6)`；原生玻璃使用系统阴影 |
| 遮罩 / 外部点击 | 无视觉压暗。点内容区、导航栏或标签栏时只收起自绘菜单（窗口级展示） |
| 抓手 / 滑动关闭 | 均关闭 |
| 动画 | `.morph(0.6, duration: 0.28, dampingRatio: 0.86)`：玻璃从来源按钮长成面板，内容后淡入 |
| 行字体 / 行内边距 | 17 点系统字体；上下 12、leading/trailing 各 16 点；最小行高 48 点 |
| 分组标题 | 13 点 semibold、secondaryLabel、natural 对齐；最小高度 28 点 |
| 滚动 | 组件初始化时 `scrollsOverflow = false`，由内部表格负责限高滚动 |

菜单行使用 `configuration.contentStyle.buttonFont` 和 `buttonContentInsets`；分组标题使用 `titleFont`、`titleColor` 和 `titleAlignment`。默认启用 Dynamic Type，字号变大或文字换行会提高行高。材质、外部尺寸与间距分别通过 `appearance`、`layout` 修改。泛用 `.menu` 预设本身仍允许外层溢出滚动；整份替换组件的 `configuration` 时应继续设置 `scrollsOverflow = false`，保持内部表格滚动。

自定义内容也可选择 `.menu` 配置及 `.anchored` 位置，直接设置 `layout.anchorRect`，坐标必须属于实际展示宿主。有效来源矩形的中点优先于 `anchorPoint` 用于选区，允许零尺寸的点锚点。无效或缺少来源矩形时回退到选定可用区的居中位置。

#### 系统原生菜单

同一组菜单项有两条原生路径，外观、展开形变和点外部收起都由 UIKit 负责：

| 入口 | 适用场景 |
| --- | --- |
| `BoneMenuView.makeNavigationMenu(items:)`（iOS 16+） | 生成 `UIMenu`：挂到 `UIBarButtonItem.menu`、`UIButton.menu`，或传给 BoneShellKit 0.15+ 的 `NavigationAction.menuProvider`。 |
| `BoneMenuView.installSystemMenu(on: button, items:)`（iOS 26+） | 任意 `UIButton`：设置 `menu` 并开启 `showsMenuAsPrimaryAction`，适用于自绘导航栏、工具栏和页面内容按钮。 |

两者的 `items` 闭包都在每次展开时运行，可读到最新选中与禁用状态。iOS 26 的玻璃外观与展开形变由系统在该版本上自动提供，不需要额外开关。`installSystemMenu` 必须在用户点按之前调用（按钮创建后或 `viewDidLayoutSubviews`），安装后不必再创建 `BoneMenuView`，该按钮的点击也不再进入原动作。系统菜单支持标题、图标、分组、选中、禁用和危险色；`dismissesPopover: false` 映射为 `.keepsMenuPresented`。面板宽度、材质、圆角和动画不参与系统渲染，需要这些控制时改用自绘面板。

```swift
if #available(iOS 26.0, *) {
    BoneMenuView.installSystemMenu(on: moreButton) { [weak self] in
        self?.makeMenuItems() ?? []
    }
} else {
    let menu = BoneMenuView(anchorView: moreButton)
    menu.setItems(self.makeMenuItems())
    menu.show(from: self)
}
```

#### 原生导航菜单

将 `BoneMenuView.makeNavigationMenu(items:)` 挂到 `UIBarButtonItem.menu`（iOS 16+）。轻点按钮展开，点外部收起；在 iOS 26 的液态玻璃导航栏上，玻璃外观与展开转场由 UIKit 自动提供。闭包在每次展开时运行，可读取最新的选中和禁用状态。

```swift
if #available(iOS 16.0, *) {
    let menu = BoneMenuView.makeNavigationMenu { [weak self] in
        self?.makeMenuItems() ?? [] // 返回 [BoneMenuView.Item]
    }
    let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis"), menu: menu)
    more.accessibilityLabel = "更多操作"
    more.preferredMenuElementOrder = .fixed
    navigationItem.rightBarButtonItem = more
}
```

普通导航和 iOS 26 之前的系统可将同一组菜单项传给 `BoneMenuView(anchorView:)` 的 `setItems(_:)`，再调用 `show(from:)`。默认点到业务窗口内的菜单外区域时只收起菜单。需要指定窗口层级或容器时使用 `show(over:)`。

原生菜单映射分组、图标、选中、禁用和危险状态。`.highlighted` 使用系统标准行外观，`dismissesPopover: false` 请求 UIKit 保持菜单打开。原生菜单的布局、材质和回调时机遵循系统行为。需要自定义这些行为时可直接展示 `BoneMenuView`。

<a id="titles"></a>

## 4. 字体、对齐与内容间距

确认框、输入框和操作列表的标题、说明及关闭按钮通过 `configuration.contentStyle` 设置；它是值类型，可复用于多个弹窗。Alert 标题默认 **18 点粗体**、正文 **17 点**；`BoneDrawerSheetView` 标题默认 **17 点 semibold**、居中，说明为 **14 点**，内容内边距 top/leading/trailing 为 0、bottom 为 20。操作列表行字体、行高、分隔线及表头间距通过 `sheetConfig` 设置，见第 3.3 节。以下为 Alert 的样式示例：

```swift
let alert = BoneAlertView(title: "保存设置", message: "确认保存当前配置？") {}
var style = PopoverContentStyle()
style.titleFont = UIFont.boldSystemFont(ofSize: 18)
style.messageFont = UIFont.systemFont(ofSize: 16)
style.buttonFont = UIFont.systemFont(ofSize: 17, weight: .medium)
style.inputFont = UIFont.systemFont(ofSize: 17)
style.titleColor = .label
style.messageColor = .secondaryLabel
style.titleAlignment = .center
style.messageAlignment = .left
style.contentInsets = NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
style.titleToContentSpacing = 12
style.contentToButtonsSpacing = 20
style.buttonSpacing = 12
style.buttonContentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
style.buttonLayout = .automatic
style.adjustsFontForContentSizeCategory = true
alert.configuration.contentStyle = style
alert.show(from: presenter)

// 显示期间也可逐项修改，控件和弹窗尺寸会自动刷新。
alert.configuration.contentStyle.messageFont = UIFont.systemFont(ofSize: 18)
alert.configuration.contentStyle.contentToButtonsSpacing = 24
```

下表字段通过 `configuration.contentStyle` 访问，默认值来自 `PopoverContentStyle()`。字体为基础 `UIFont`，尺寸和间距单位为点。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `titleFont` | 标题字体 | `.boldSystemFont(ofSize: 18)` | Alert 标题基础字体；操作列表默认 17 点 semibold。 |
| `messageFont` | 正文字体 | `.systemFont(ofSize: 17)` | 正文和说明文字的基础字体；操作列表默认 14 点。 |
| `buttonFont` | 按钮字体 | `.systemFont(ofSize: 17)` | Alert 确认、取消按钮及菜单行字体；底部操作列表行使用 `sheetConfig.fontSize`。 |
| `inputFont` | 输入字体 | `.systemFont(ofSize: 17)` | 单字段输入框的基础字体。 |
| `titleColor` | 标题颜色 | `.label` | 标题文字颜色，支持系统深浅色。 |
| `messageColor` | 正文颜色 | `.secondaryLabel` | 正文文字颜色，支持系统深浅色。 |
| `titleAlignment` | 标题对齐 | `.left` | 独立控制标题对齐；操作列表默认 `.center`。 |
| `messageAlignment` | 正文对齐 | `.natural` | 按正文书写方向对齐，也可明确指定。 |
| `contentInsets` | 内容内边距 | 四边各 24 | 内容区域留白，不包含抓手；操作列表默认 top/leading/trailing 为 0、bottom 为 20。 |
| `titleToContentSpacing` | 标题到内容间距 | 14 | 标题到正文或输入框的距离；操作列表无说明时到列表的距离使用 `sheetConfig.listTopSpacing`。 |
| `contentToButtonsSpacing` | 内容到按钮间距 | 14 | Alert 正文或输入框到按钮区域的距离。 |
| `buttonSpacing` | 按钮间距 | 12 | Alert 横排、竖排按钮之间的距离；不控制表格行间距。 |
| `buttonContentInsets` | 按钮内边距 | 上下 12，leading/trailing 各 16 | Alert 按钮及菜单行文字和图标周围的留白。 |
| `closeButtonImage` | 操作列表关闭按钮图标 | `nil` | `nil` 使用 13 点 semibold 的 `chevron.down`（比居中位置低 1.5 点）；替换后仍沿用标题色与居中位置。 |
| `closeButtonSize` | 操作列表关闭按钮边长 | 40 点 | 方形命中区；非有限或非正值回退 40 点。 |
| `adjustsFontForContentSizeCategory` | 动态字号 | `true` | 随系统文字大小缩放基础字体；设为 `false` 使用固定字号。 |
| `buttonLayout` | Alert 按钮排列 | `.automatic` | 支持自动、等宽横排、等宽竖排；不参与操作列表的 UITableView 布局。 |

传入基础字体即可，无需预先调用 `scaledFont`。Alert 默认系统字号下标题为 18 点粗体；开启 Dynamic Type 后会随系统文字大小变化。要求固定字号时将 `adjustsFontForContentSizeCategory` 设为 `false`。Alert 的自动按钮排列会综合实际字体、内部留白和按钮间距判断宽度；辅助功能字号下自动使用竖排，关闭字体缩放也保留这一排列策略。Alert 按钮最小高度 44 点，输入框最小高度 48 点；大字体或更大的按钮内边距可继续撑高。操作列表的行高由 `sheetConfig.cellHeight` 决定，调整行字体时一并设置所需行高。

`BoneAlertView.titleAlignment`、`BoneDrawerSheetView.titleAlignment` 以及 Alert 的 `buttonLayout` 都直接读写同一份 `contentStyle`。标题支持 `.left`、`.center`、`.right`，不会改变正文的独立对齐。直接修改 label 的字体、颜色或对齐，会在下一次样式刷新（包括外观配置或系统字号变化）时被覆盖。按钮标题、图标及已有输入内容和焦点会保留；操作列表行文字通过 `sheetConfig` 定制。

整份赋值 `configuration` 会同时替换内容样式；仅修改 `configuration.appearance` 或 `layout` 则保留当前 `contentStyle`。同一份样式赋给多个弹窗后，各自保存副本，后续修改其中一个不会影响其他弹窗。自定义内容可以覆盖 `applyContentStyle()` 将样式应用到业务控件，并在构建完控件后主动调用一次；SDK 在配置和系统字号变化时调用该钩子，并请求宿主重新布局。

`contentStyle` 负责标题、说明和 Alert 按钮的内部样式；操作列表的表头、行与列表间距使用 `sheetConfig`。外部留白、最大尺寸属于 `layout`，材质、圆角和阴影属于 `appearance`。间距负值按 0 处理，非有限值回退为对应默认值。内容栈不重复叠加外部已经避让的安全区。底部弹窗的抓手位于内容上方，因此标题到整个面板顶部的距离还会包含抓手区域。

<a id="appearance"></a>

## 5. 外观与液态玻璃

### 5.1 选择材质

| 外观 | iOS 26+ 且构建支持原生玻璃 | 较低系统或编译回退路径 |
| --- | --- | --- |
| `PopoverAppearance()` / `.material = .automatic` | 原生液态玻璃 | 纯色表面 |
| `.classic` | 纯色表面，圆角默认 16 点 | 相同 |
| `.frosted` | 系统 material 模糊 | 相同 |
| `.liquidGlass` | 原生 `UIGlassEffect` | `.systemMaterial` 模糊 |
| `.material = .solid` | 自定义纯色 | 相同 |
| `.material = .blur(style)` | 指定 `UIBlurEffect.Style` | 相同 |

```swift
let popover = BonePopoverView(configuration: .bottomSheet)
var appearance = PopoverAppearance.liquidGlass
appearance.tintColor = .systemIndigo
appearance.cornerRadius = 28
appearance.borderWidth = 0
appearance.backdropOpacity = 0.25
popover.configuration.appearance = appearance
popover.show(from: presenter)
```

`backgroundColor` 用于纯色表面和降低透明度时的回退；它不会给原生玻璃加一层实色填充。玻璃染色使用 `tintColor`，在模糊回退路径上不保证相同染色效果。


遮罩有两个独立开关：`backdropOpacity` 控制压暗浓度，`backdropGlass` 选择是否把身后内容虚化。两者组合即「只压暗 / 压暗+虚化 / 只虚化」：

```swift
popover.configuration.appearance.backdropOpacity = 0      // 不压暗
popover.configuration.appearance.backdropGlass = true    // 只留玻璃虚化
popover.configuration.appearance.backdropGlassStyle = .systemThinMaterial
```

`showsBackdrop = false` 会同时关掉压暗与虚化（遮罩整体关闭）；开启「减弱透明度」且 `respectsReduceTransparency` 为 `true`（默认）时玻璃不生效，只剩压暗，与系统的模糊降级一致。
### 5.2 外观字段

字段通过 `configuration.appearance` 访问，下表默认值来自 `PopoverAppearance()`。`.classic` 将材质设为纯色、圆角设为 16 点；通用 `.bottomSheet` 使用纯色 `systemBackground`、圆角 16 点仅顶部两角、无抓手、无背景遮罩且不叠加阴影。`BoneDrawerSheetView` 在此基础上改用 `systemGroupedBackground` 并显示抓手。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `material` | 面板材质 | `.automatic` | 支持自动、纯色、系统模糊和原生液态玻璃。 |
| `backgroundColor` | 面板背景色 | `.secondarySystemBackground` | 用于纯色材质及降低透明度时的回退。 |
| `tintColor` | 玻璃染色 | `nil` | 原生液态玻璃的染色；模糊回退效果可能不同。 |
| `interactiveLiquidGlass` | 玻璃交互 | `true` | iOS 26 原生玻璃随按压形变、光泽跟随手指流动；关闭后保留静态玻璃。 |
| `cornerRadius` | 面板圆角 | 24 点 | 面板内容与材质轮廓的圆角半径。 |
| `maskedCorners` | 圆角作用角 | 四角 | 仅这些角应用圆角，映射 CALayer 的 maskedCorners；底部 sheet 可只圆顶部两角。 |
| `borderColor` | 边框颜色 | `.separator` | 面板前景边框的颜色。 |
| `borderWidth` | 边框宽度 | 0 点 | 设置大于 0 时显示配置边框；增强对比度时系统可提高宽度。 |
| `shadowColor` | 阴影颜色 | `.black` | 自定义面板阴影的颜色。 |
| `shadowOpacity` | 阴影不透明度 | 0.16 | 自定义阴影的浓度。 |
| `shadowRadius` | 阴影模糊半径 | 24 点 | 自定义阴影的模糊范围。 |
| `shadowOffset` | 阴影偏移 | `(width: 0, height: 8)` | 自定义阴影的水平与垂直偏移。 |
| `addsShadowToLiquidGlass` | 玻璃额外阴影 | `false` | 是否在原生玻璃系统阴影外叠加上述自定义阴影。 |
| `backdropColor` | 遮罩颜色 | `.black` | 面板外部背景遮罩的颜色。 |
| `backdropOpacity` | 遮罩不透明度 | 0.32 | 遮罩的视觉浓度，不控制点击是否穿透。 |
| `backdropGlass` | 玻璃遮罩 | `false` | 为遮罩叠加玻璃模糊，把身后内容虚化；默认关闭，只压暗。 |
| `backdropGlassStyle` | 玻璃遮罩材质 | `.systemUltraThinMaterial` | `backdropGlass` 为 `true` 时的模糊材质；关闭时不生效。 |
| `showsGrabber` | 显示抓手 | `false` | 是否在面板内容上方显示拖拽指示条。 |

### 5.3 玻璃边缘和阴影

原生玻璃直接通过效果视图自身的 `cornerConfiguration` 定义圆角。文字和按钮位于独立前景层，避免材质合成影响清晰度。

玻璃默认使用系统边缘和阴影，不额外叠加普通卡片阴影。确实需要额外阴影时，设置 `appearance.addsShadowToLiquidGlass = true`，再调整 `shadowColor`、`shadowOpacity`、`shadowRadius` 和 `shadowOffset`。经典、模糊和旧系统回退使用这些可配置阴影。

保持业务内容和 `baseView` 背景透明，避免不透明业务底色盖住玻璃；对玻璃祖先再添加遮罩或裁切，也可能切掉边缘光影。

### 5.4 完全替换背景

```swift
let popover = BonePopoverView(configuration: .centerDialog)
let background = UIView()
background.backgroundColor = .systemTeal
popover.customBackgroundView = background
popover.show(from: presenter)
```

`customBackgroundView` 只替换面板外壳里的材质层（`effectView`），按面板大小布局：圆角、边框、阴影、抓手和内容裁剪仍由外壳负责，业务内容始终画在它上方。设回 `nil` 后恢复 `configuration.appearance` 指定的材质。层级关系见 [视图层级](#extension)。

系统开启“降低透明度”时，内置材质默认回退为纯色；自定义背景由应用负责无障碍可读性。SDK 还支持深浅色系统颜色和动态字号。

<a id="layout"></a>

## 6. 弹窗位置与尺寸

### 6.1 使用布局预设

| `PopoverConfiguration` 预设 | 位置 | 最大宽度 | 默认动画 | 默认拖拽 |
| --- | --- | --- | --- | --- |
| `.bottomSheet` | 底部，贴底、无外部留白 | 560 点 | 底部滑入（0.15 秒） | 开，自动向下 |
| `.centerDialog` | 居中 | 420 点 | 缩放 | 关 |
| `.topBanner` | 顶部 | 560 点 | 顶部滑入 | 开，自动向上 |
| `.sidePanel` | trailing 侧，高度填满 | 400 点 | trailing 侧滑入 | 开，自动向外 |
| `.menu` | 来源控件下方，空间不足翻上 | 320 点，默认固定 260 点 | 玻璃从来源控件长出（0.28 秒） | 关 |

通用 `.bottomSheet` 使用纯色表面、圆角 16 点仅顶部两角、贴底无外部留白，宽度取所在可用区并受 560 点上限约束，默认不显示背景遮罩和抓手，也不叠加阴影，内置标题默认居中。`BoneDrawerSheetView` 在此基础上使用分组面板底色并显示抓手；其标题与两侧按钮布局由 `sheetConfig.headerInset` 和 `titleAlignment` 控制。`.topBanner` 的背景遮罩透明度默认是 0.12，不会自动消失；`.centerDialog` 和 `.sidePanel` 默认 0.32。

`BonePopoverView` 无配置初始化时默认使用居中预设；`BonePopoverView(contentView:)` 默认使用底部预设。直接创建 `PopoverConfiguration()` 的默认布局是底部。

整份赋值 `popover.configuration = .bottomSheet` 会重置此前修改的整份配置。建议先选择预设，再修改样式和交互。

`BoneAlertView` 的确认框与输入框在居中预设基础上，额外采用左右各 **32 点外部间距**，以及 **420 × 600 点最大尺寸**。通用 `.centerDialog` 和操作列表的原始默认值不受影响。

### 6.2 布局字段与宽高设置

字段通过 `configuration.layout` 访问，默认值来自 `PopoverLayout()`；预设覆盖值见第 6.1 节。所有几何均使用展示宿主的局部坐标，尺寸单位为点。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `placement` | 面板位置 | `.bottom` | 支持底部、居中、顶部、leading、trailing 与 `.anchored` 来源旁展开；水平方向跟随 RTL。 |
| `width` | 宽度规则 | `.fill` | 使用内容、固定值、可用宽度比例或填满规则。 |
| `height` | 高度规则 | `.content` | 使用内容、固定值、可用高度比例或填满规则。 |
| `maximumWidth` | 最大宽度 | 560 | 限制面板宽度；实际可用空间更小时继续缩小。 |
| `maximumHeight` | 最大高度 | `.greatestFiniteMagnitude` | 默认不额外设置有限上限，仍受当前可用空间约束。 |
| `margins` | 面板外边距 | 四边各 12 | 安全区和排除区域之外，面板与可用区域边缘的最小留白。 |
| `regionPreference` | 可用区域偏好 | `.automatic` | 支持自动、最大区域、leading、trailing、顶部或底部偏好。 |
| `anchorPoint` | 关联位置 | `nil` | 提供宿主坐标中的触发点，优先选择与该点相关的可用区域。 |
| `anchorRect` | 来源矩形 | `nil` | `.anchored` 使用的宿主局部矩形；有效矩形中点优先于 anchorPoint 用于选区。 |
| `anchorSpacing` | 来源间距 | 8 | 菜单与来源矩形的间隔；负值按 0 处理，非有限值回退 8。 |
| `avoidsKeyboard` | 避让键盘 | `true` | 从布局空间中排除有效的键盘区域。 |
| `avoidsReservedRegions` | 避让系统保留区域 | `true` | 避让折叠分隔、摄像头遮挡等活动区域；支持自定义区域注入。 |

```swift
let popover = BonePopoverView(configuration: .bottomSheet)
popover.configuration.layout.width = .fill
popover.configuration.layout.height = .fraction(0.7)
popover.configuration.layout.maximumWidth = 600
popover.configuration.layout.maximumHeight = 700
popover.configuration.layout.margins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
popover.show(from: presenter)
```

| `PopoverDimension` 取值 | 名称 | 说明 |
| --- | --- | --- |
| `.content` | 按内容测量 | 使用 Auto Layout 内容或自定义测量结果。 |
| `.fixed(points)` | 固定尺寸 | 请求固定点数，仍受可用区域和最大尺寸约束。 |
| `.fraction(value)` | 按比例 | 使用选定可用区域的宽或高比例，比例限制在 0～1。 |
| `.fill` | 填满区域 | 填满选定可用区域，仍受最大尺寸约束。 |

`.content` 默认主要用于测量内容高度。若需要特定内容宽度，可提供合适的 `preferredContentSize`，或覆盖 `preferredPopoverSize(fitting:)`；默认测量实现会优先使用传入的可用宽度。

布局位置还可选择 `.leading` / `.trailing`。这两个位置随 RTL 语义变化；滑动方向中的 `.left` / `.right` 则始终是物理方向。

### 6.3 Alert 外部间距与 iPad 最大尺寸

```swift
let alert = BoneAlertView(title: "项目设置", message: "确认使用当前设置？") {}
alert.horizontalMargin = 40
alert.maximumSize = CGSize(width: 480, height: 560)
alert.show(from: presenter)
```

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `horizontalMargin` | 左右外边距 | 32 点 | 同时写入 `layout.margins.left` 与 `right`，读取时返回左侧值。 |
| `maximumSize` | 最大面板尺寸 | 420 × 600 点 | 同时设置 `layout.maximumWidth` 与 `maximumHeight`，实际尺寸仍受可用空间限制。 |

这两个属性可在显示前或显示期间修改。外部间距从安全区及折叠区域之外的可用矩形边缘计算，与标题、正文和按钮的 24 点内部边距不同。需要左右不同的间距时，直接修改 `layout.margins`；此时 `horizontalMargin` 读取左侧值。

最大尺寸在 iPad、Duo 和其他窗口尺寸下都生效，不通过机型名称或 `regular` 尺寸类别猜测设备。面板实际宽高取内容请求、最大尺寸和当前可用空间的限制：iPad 全屏不会无限放大，窄分屏、键盘及折叠区域较小时仍会继续缩小；超高内容默认可滚动到操作按钮。

先选择配置预设，再设置 `horizontalMargin` 和 `maximumSize`。之后整份赋值 `alert.configuration = .centerDialog` 等预设，会替换它们对应的底层配置值。请传入非负有限值；负值按 0 处理，非有限值会被忽略。

<a id="outside-touch"></a>

## 7. 背景、外部点击和触摸穿透

字段通过 `configuration` 访问；遮罩颜色和不透明度位于其 `appearance` 中。下表为基础配置默认值，输入框预设禁止外部点击关闭。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `showsBackdrop` | 显示遮罩 | `true` | 只控制视觉遮罩，不控制触摸是否传给底层。 |
| `interfaceStyle` | 界面样式覆盖 | `.unspecified` | 默认跟随宿主与系统；设为 `.light` / `.dark` 固定弹层与遮罩外观，设回 `.unspecified` 恢复继承。 |
| `backdropAccessibilityLabel`（在 `BonePopoverView` 上） | 遮罩辅助功能标签 | `nil` | 默认 `NSLocalizedString("Dismiss")`；赋值后立即生效。 |
| `appearance.backdropColor` | 遮罩颜色 | `.black` | 外部背景遮罩的颜色。 |
| `appearance.backdropOpacity` | 遮罩不透明度 | 0.32 | 遮罩的视觉浓度；顶部通知预设为 0.12。 |
| `appearance.backdropGlass` | 玻璃遮罩 | `false` | 是否在压暗层之外叠加背景模糊；与 backdropOpacity 独立，需同时开启 showsBackdrop。 |
| `appearance.backdropGlassStyle` | 玻璃遮罩材质 | `.systemUltraThinMaterial` | 玻璃开启时使用的模糊材质。 |
| `presentationScope` | 展示范围 | `.window` | `.window` 在源业务窗口之上展示，覆盖导航栏、标签栏，外部点击不会落到它们身上；`.page` 只覆盖内容页，导航栏与标签栏保持可交互。穿透模式始终为页面级。 |
| `dismissOnBackdropTap` | 外部点击关闭 | `true` | 不穿透时，点击面板外部是否请求关闭；输入框预设为 `false`。 |
| `allowsEventPenetration` | 外部触摸穿透 | `false` | 是否让面板外部触摸进入底层页面或窗口。 |
| `autoHideWhenPenetrated` | 穿透后关闭 | `false` | 穿透模式下，真实点击结束后是否同时请求关闭。 |

### 7.1 常用组合

以下结果假设关闭请求未被 `shouldDismiss` 拦截。

| 想要的行为 | `showsBackdrop` | `allowsEventPenetration` | `dismissOnBackdropTap` | `autoHideWhenPenetrated` | 底层收到点击 |
| --- | --- | --- | --- | --- | --- |
| 有遮罩，点外部关闭 | `true` | `false` | `true` | 不参与 | 否 |
| 无遮罩，点外部关闭 | `false` | `false` | `true` | 不参与 | 否 |
| 点外部不关闭，也不操作底层 | 任意 | `false` | `false` | 不参与 | 否 |
| 点击传给底层，弹窗保留 | 任意 | `true` | 不参与 | `false` | 是 |
| 点击传给底层，同时关闭弹窗 | 任意 | `true` | 不参与 | `true` | 是 |

**透明背景不等于触摸穿透。** `showsBackdrop = false` 或 `backdropOpacity = 0` 只改变视觉；不穿透时仍有透明点击层，可以关闭弹窗或拦截外部操作。

**导航栏和标签栏也属于「外部」。** 默认 `.window` 范围覆盖整个业务窗口，点导航栏返回、搜索或底部标签只会收起弹层，不会触发业务控件。需要「点导航栏能返回、点标签能切换」这类交互时设置 `configuration.presentationScope = .page`：弹层只挂到内容页，导航栏与标签栏保持可操作，但也就无法被遮罩拦截。`allowsEventPenetration = true` 时仍保留穿透并回到页面级，`.window` 不改变穿透语义。

### 7.2 隐藏背景但允许点外部关闭

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.configuration.showsBackdrop = false
popover.configuration.dismissOnBackdropTap = true
popover.configuration.allowsEventPenetration = false
popover.show(from: presenter)
```

### 7.3 穿透并关闭

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.configuration.showsBackdrop = false
popover.configuration.allowsEventPenetration = true
popover.configuration.autoHideWhenPenetrated = true
popover.show(from: presenter)
```

穿透模式由 `autoHideWhenPenetrated` 决定是否自动关闭，`dismissOnBackdropTap` 不参与这一判断。若关闭被拦截，底层仍收到该次点击。

穿透只影响弹窗外部、并且位于展示容器范围内的触摸。穿透自动关闭针对点击结束，不表示任意拖动、滚动开始都会关闭。命中测试查询本身不会触发关闭。

开启穿透时，SDK 不再把浮层作为辅助功能模态区域，底层页面仍可参与辅助功能导航。

<a id="backdrop-glass"></a>

### 7.4 玻璃遮罩与不透明度

底部操作列表默认关闭背景遮罩。需要虚化底层页面时，显式打开 `showsBackdrop` 和 `appearance.backdropGlass`，再独立设置压暗程度：

```swift
let sheet = BoneDrawerSheetView(title: "玻璃遮罩")
sheet.addButton(text: "完成") {}
sheet.configuration.showsBackdrop = true
sheet.configuration.appearance.backdropGlass = true
sheet.configuration.appearance.backdropOpacity = 0 // 只虚化，不压暗；设为 0.12 可轻微压暗
sheet.show(from: presenter)
```

`backdropGlassStyle` 默认 `.systemUltraThinMaterial`，可替换为其他 `UIBlurEffect.Style`。显示期间修改这些字段会实时刷新；`showsBackdrop = false` 同时隐藏模糊与压暗，系统开启降低透明度时不显示模糊。是否允许外部点击、关闭或穿透仍由对应交互字段控制。

<a id="swipe"></a>

## 8. 多方向滑动关闭

字段位于 `configuration`，默认值来自 `PopoverConfiguration()`；居中预设将拖拽总开关设为 `false`。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `allowsDragToDismiss` | 启用拖拽关闭 | `true` | 拖拽总开关；关闭时不响应任何关闭方向。 |
| `allowedSwipeDirections` | 允许关闭方向 | `.automatic` | 设置物理方向组合，或根据面板位置自动选择。 |
| `swipeThreshold` | 关闭阈值 | 100 点 | 沿关闭方向的投影距离达到阈值时关闭；快滑包含速度贡献。 |

### 8.1 开启居中弹窗四向拖拽

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.configuration.allowsDragToDismiss = true
popover.configuration.allowedSwipeDirections = .all
popover.configuration.swipeThreshold = 100
popover.show(from: presenter)
```

方向类型为 `PopoverSwipeDirection`，支持：

| 取值 | 行为 |
| --- | --- |
| `.left` / `.right` / `.up` / `.down` | 单个物理方向 |
| `[.left, .down]` 等组合 | 只允许指定方向 |
| `.all` | 四向 |
| `.horizontal` / `.vertical` | 左右 / 上下 |
| `.none` | 不允许任何方向 |
| `.automatic` | 按位置向外：底部向下、顶部向上、两侧向外；居中开启拖拽后为四向 |

`allowsDragToDismiss = false` 是总开关，优先于方向配置。居中预设默认关，因此只改成 `.all` 不足以开启居中拖拽。

### 8.2 阈值、取消和滚动协调

`swipeThreshold` 默认 100 点。慢速拖动要超过该距离；快速滑动使用下面的投影距离判断：

```text
投影距离 = 当前沿关闭方向的位移 + 松手时沿该方向的速度 × 0.15 秒
```

这意味着短距离快滑也可能关闭。阈值是点数，不是百分比。方向在拖动开始时锁定；取消、位移不足、明显反向收回或关闭被拦截时，弹窗回弹。

拖动标题、说明或其他非控件区域。按钮、输入框等控件保留自身触摸行为。触摸从滚动视图开始时，内容在相应方向还能滚动，就优先滚动；达到对应边界后才允许拖动弹窗。

非穿透弹窗显示期间，SDK 暂停宿主导航控制器的边缘返回，以及 iOS 26 起的整页返回手势，避免未允许的右滑反而返回底层页面。最后一个相关弹窗关闭后恢复原启用状态。穿透模式保留底层导航行为。

<a id="animation"></a>

## 9. 动画

### 9.1 动画预设

| 取值 | 名称 | 默认参数 | 说明 |
| --- | --- | --- | --- |
| `.slide(edge)` | 边缘滑入 | 0.32 秒、阻尼比 1 | 支持顶部、底部、leading 与 trailing 边缘。 |
| `.fade` | 淡入淡出 | 0.2 秒、阻尼比 1 | 隐藏端点不透明度为 0。 |
| `.scale` | 缩放 | 0.25 秒、阻尼比 1 | 隐藏端点缩放至 0.92，并将不透明度设为 0。 |
| `.spring` | 弹簧缩放 | 0.4 秒、阻尼比 0.82 | 隐藏端点缩放至 0.88，并将不透明度设为 0。 |
| `.morph(factor)` | 从来源控件长出 | 0.6 倍、0.28 秒、阻尼比 0.86 | 有 `layout.anchorRect` 时用同材质的玻璃从来源控件长到面板尺寸，内容后淡入；没有锚点时按 `factor` 缩放。 |
| `.none` | 无动画 | 0 秒 | 立即展示或关闭。 |

### 9.2 动画字段

字段通过 `configuration.animation` 访问。`PopoverAnimation` 初始化时必须提供 `hiddenState`，`duration` 和 `dampingRatio` 的默认参数如下；各预设可覆盖它们。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `duration` | 动画时长 | 0.32 秒 | 展示与程序关闭的过渡时长；初始化时负值按 0 处理。 |
| `dampingRatio` | 阻尼比 | 1 | 小于 1 时有弹性；初始化时限制在 0.1～1。 |
| `hiddenState` | 隐藏端点闭包 | 初始化时必传 | 接收面板 frame、容器 bounds 和 RTL 状态，返回 `PopoverVisualState`。 |
| `scalesFromAnchor` | 锚点缩放 | `false` | 以 `layout.anchorRect` 中心为缩放原点。 |
| `morphsFromAnchor` | 锚点长出 | `false` | 先用同材质玻璃从锚点长到面板尺寸；`.morph` 预设开启，没有锚点时回退到 `scalesFromAnchor`。 |

隐藏端点闭包的三个参数如下，名称可由调用方自定义：

| 参数 | 名称 | 类型 | 说明 |
| --- | --- | --- | --- |
| `panel` | 面板矩形 | `CGRect` | 当前布局计算出的面板 frame，使用宿主局部坐标。 |
| `container` | 容器矩形 | `CGRect` | 当前展示宿主的 bounds。 |
| `isRightToLeft` | 从右向左布局 | `Bool` | 根据界面布局方向解析 leading/trailing。 |

`PopoverVisualState` 定义自定义动画的隐藏端点：

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `transform` | 几何变换 | `.identity` | 隐藏端点的平移、缩放等变换。 |
| `opacity` | 不透明度 | 1 | 隐藏端点的不透明度；设为 0 可配合淡入淡出。 |

```swift
let popover = BonePopoverView(configuration: .bottomSheet)
popover.configuration.animation = .slide(.bottom, duration: 0.35, dampingRatio: 0.9)
popover.show(from: presenter)
```

自定义动画提供隐藏端点；显示端点是单位变换和透明度 1：

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.configuration.animation = PopoverAnimation(duration: 0.3, dampingRatio: 0.9) { _, _, _ in
    PopoverVisualState(
        transform: CGAffineTransform(translationX: 0, y: 32).scaledBy(x: 0.96, y: 0.96),
        opacity: 0
    )
}
popover.show(from: presenter)
```

程序关闭按配置的隐藏路径退出；滑动关闭沿锁定的手指方向退出，不改写原入场配置。出现动画可以被关闭打断。

默认尊重系统“减弱动态效果”，使用较温和的淡入淡出。`respectsReduceMotion` 可以控制该行为；通常保留默认值即可。

<a id="lifecycle"></a>

## 10. 回调、关闭拦截与状态

下表列出 `BonePopoverView` 的回调、关闭方法与只读状态；“—”表示方法本身没有字段默认值。

| 字段或方法 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `onDidShow` | 展示完成回调 | `nil` | 展示完成后调用；中途关闭不会进入此回调。 |
| `shouldDismiss` | 关闭请求拦截 | `nil` | 接收关闭原因，返回是否允许外部点击、穿透、滑动或辅助功能关闭。 |
| `notificationDismissComplete` | 关闭完成回调 | `nil` | 每次实际关闭完成并清理后调用一次。 |
| `notificationHidden(type:)` | 关闭原因钩子 | 默认空实现 | 子类可覆盖，实际移除后调用，参数为关闭原因。 |
| `hidden(completion)` | 程序关闭 | — | 直接请求关闭，资源移除后执行 completion。 |
| `dismissPopover(animated:reason:completion:)` | 指定方式关闭 | — | 可选择是否动画、关闭原因和 completion。 |
| `presentationState` | 展示状态 | `.hidden` | 只读；取值为 hidden、presenting、presented 或 dismissing。 |
| `isPresented` | 是否处于展示流程 | `false` | 只读；非 hidden 时均为 true，包含关闭动画期间。 |

重复关闭请求的 completion 会合并到同一次实际关闭后，各执行一次；实际关闭通知只发一次。实例关闭后可再次使用。

### 10.1 关闭原因

| `PopoverDismissReason` | 来源 |
| --- | --- |
| `.normal` | 程序关闭，内置确认 / 取消等直接关闭 |
| `.penetration` | 外部点击关闭，包括穿透点击后的自动关闭 |
| `.slide` | 滑动关闭 |
| `.accessibility` | 辅助功能退出手势 |
| `.hostRemoved` | 展示宿主离开窗口后自动清理 |

`CLPopoverDismissType` 是 `PopoverDismissReason` 的类型别名；编写穷举 switch 时应处理表中的全部关闭原因。

### 10.2 拦截关闭的范围

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.shouldDismiss = { _ in
    // 拒绝外部点击、滑动和辅助功能退出等关闭请求。
    false
}
popover.show(from: presenter)
// 任务结束或业务决定退出时，仍可直接调用 popover.hidden()。
```

`shouldDismiss` 处理外部点击、穿透自动关闭、滑动和辅助功能退出请求。**它不会阻止直接调用 `hidden()` / `dismissPopover()`，也不会阻止内置确认、取消和默认关闭动作的按钮流程。** 宿主移除时的清理也不依赖该拦截。

需要“工作中连确认 / 取消都不可关闭”的业务，应同时禁用或替换相应按钮动作，并在适当时机恢复。不能只设置 `shouldDismiss = { _ in false }` 就假定所有路径都被锁住。

持有弹窗的业务对象在给它设置闭包时，通常应使用 `[weak self]` 避免循环持有。清理请求、播放器或网页任务可放到关闭钩子里，不要只依赖用户点击某个按钮。

<a id="extension"></a>

## 11. 自定义内容与子类

### 11.1 视图层级：内容层与面板外壳

自定义面板时只需关心 `baseView`。面板外壳由 SDK 持有，不对外暴露，也不应把自己拼进去：

```text
PopoverHostView                 遮罩与命中区域，拦截/放行外部点击
└─ PopoverSurfaceView           面板外壳：圆角、边框、阴影、抓手、内容裁剪
   ├─ effectView                背景材质（appearance.material），customBackgroundView 落在这里
   └─ foregroundView
      └─ contentContainer
         └─ UIScrollView        外套滚动容器，受 scrollsOverflow 控制
            └─ popover.view     BonePopoverView 的根视图
               └─ baseView      ← 业务内容层：你的控件都加在这里
```

| 想改的内容 | 改哪里 |
| --- | --- |
| 面板里画什么 | `baseView.addSubview(_:)`、`setContentView(_:)` 或 `BonePopoverView(contentView:)` |
| 材质、圆角、边框、阴影、抓手 | `configuration.appearance` |
| 背景图、渐变等自定义材质 | `customBackgroundView`（替换 `effectView` 里的材质，外壳仍负责裁剪与阴影） |
| 内容尺寸 | `preferredContentSize` 或覆盖 `preferredPopoverSize(fitting:)` |
| 面板位置、动画、遮罩、滑动关闭 | `configuration.layout` / `.animation` / `.showsBackdrop` / `.allowedSwipeDirections` |

尺寸测量针对 `baseView`：默认实现按可用宽度（`.content` 宽度模式下按算出的最终宽度再测一次）做压缩测量，用测得高度决定面板高度；内容变化后调用 `invalidatePopoverLayout()`。`baseView` 本身保持透明，底色由外壳材质提供，直接给 `baseView` 或 `popover.view` 设不透明背景会盖住玻璃。

### 11.2 任意 Auto Layout 内容

```swift
let title = UILabel()
title.text = "阅读设置"
title.font = .preferredFont(forTextStyle: .headline)
title.adjustsFontForContentSizeCategory = true
let message = UILabel()
message.text = "这里可以继续添加应用自己的设置控件。"
message.numberOfLines = 0
message.font = .preferredFont(forTextStyle: .body)
message.adjustsFontForContentSizeCategory = true
let stack = UIStackView(arrangedSubviews: [title, message])
stack.axis = .vertical
stack.spacing = 12
stack.isLayoutMarginsRelativeArrangement = true
stack.insetsLayoutMarginsFromSafeArea = false
stack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
let popover = BonePopoverView(contentView: stack, configuration: .bottomSheet)
popover.show(from: presenter)
```

`setContentView(_:)` 会将内容约束到 `baseView` 四边，并移除此前通过该方法设置的内容。内容必须具备可测量的完整约束；不要把缺少高度信息的空容器当作可自动测量内容。默认测量无法取得有效高度时使用 300 点回退。

内容大小改变后调用 `invalidatePopoverLayout()`。也可提供 `preferredContentSize`，或覆盖下面的测量方法。

### 11.3 手动布局子类

```swift
@MainActor
final class ReaderSettingsPopover: BonePopoverView {
    private let heading = UILabel()
    private let closeButton = UIButton(type: .system)

    init() {
        super.init(nibName: nil, bundle: nil)
        configuration = .bottomSheet
        configuration.appearance = .classic
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        heading.text = "阅读设置"
        heading.font = .preferredFont(forTextStyle: .headline)
        heading.adjustsFontForContentSizeCategory = true
        closeButton.setTitle("完成", for: .normal)
        closeButton.addAction(UIAction { [weak self] _ in self?.hidden() }, for: .touchUpInside)
        baseView.addSubview(heading)
        baseView.addSubview(closeButton)
    }

    override func preferredPopoverSize(fitting availableSize: CGSize) -> CGSize {
        CGSize(width: availableSize.width, height: 320)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = max(0, baseView.bounds.width - 48)
        heading.frame = CGRect(x: 24, y: 24, width: width, height: 44)
        closeButton.frame = CGRect(x: 24, y: 252, width: width, height: 44)
    }

    override func notificationHidden(type: CLPopoverDismissType) {
        // 在此释放业务资源或结束任务。
    }
}
```

业务层只布局 `baseView` 内部控件。弹窗本身的位置、变换和动画交给 SDK，不要再修改整屏 `view.frame.origin.y` 或使用 `UIScreen.main.bounds` 定位弹窗。

复杂滚动内容还可覆盖 `shouldBeginSwipeToDismiss(_:)` 和 `shouldRecognizeSwipeToDismissSimultaneously(with:)`。前者是 SDK 自带方向与滚动检查后的附加业务限制，不会放开被配置禁用的方向。

<a id="adaptation"></a>

## 12. 键盘、长内容与 Duo 适配

### 键盘与长内容

`configuration.layout.avoidsKeyboard` 默认为 `true`。组件将键盘区域纳入可用空间计算，并尝试让弹窗内的输入焦点保持可见。`isShowKeyboard` 和 `keyboardFrameEnd` 提供只读键盘状态，后者使用屏幕坐标，业务通常无需再次按键盘高度上移内容。

`configuration.scrollsOverflow` 默认为 `true`。内容高于可用空间时，外层允许滚动；包含自有 `UITableView`、`UICollectionView` 或网页滚动区域时，可以关闭外层溢出滚动，并由业务确定合理高度和内部滚动规则。

### Duo 与尺寸变化

SDK 每次布局使用当前展示容器的尺寸、安全区、键盘和活动保留区域，不按机型名称或启动时缓存的屏幕尺寸判断。

iOS 27.1 上通过系统 `.division` / `.occlusion` 查询避开活动折叠和摄像头区域，区域 frame 已包含系统边距。默认在面积相近的区域中偏向 trailing / bottom，也可选择：

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.configuration.layout.regionPreference = .trailing
popover.configuration.layout.maximumWidth = 420
popover.show(from: presenter)
```

区域偏好还支持 `.largest`、`.leading`、`.top`、`.bottom`、`.automatic`。`layout.anchorPoint` 可关联触发位置，坐标必须与 SDK 展示宿主视图一致，不是屏幕全局坐标。

自定义显示环境或测试可以通过 `reservedRegionProvider` 覆盖系统区域查询。下面仅演示注入一条竖向区域，不是设备状态检测：

```swift
let popover = BonePopoverView(configuration: .centerDialog)
popover.reservedRegionProvider = { host in
    [CGRect(x: host.bounds.midX - 12, y: 0, width: 24, height: host.bounds.height)]
}
popover.show(from: presenter)
```

`layout.avoidsReservedRegions = false` 可禁用区域避让。默认不要关闭；SDK 能调整面板位置和大小，但不会自动修复业务内容内部的硬编码宽度。

App 也需要使用支持该设备的新 SDK 构建。当前已有 Duo 模拟器与注入折叠几何验证，未完成实体 Duo 全部姿态、摄像头状态和分屏组合的验收。

<a id="reference"></a>

## 13. 配置速查

### 13.1 配置字段总表

字段位于 `popover.configuration`。下表默认值来自直接创建的 `PopoverConfiguration()`；`BonePopoverView` 无配置初始化使用 `.centerDialog`，传入自定义内容且省略配置时使用 `.bottomSheet`。整份赋值 `configuration` 会替换全部字段，预设覆盖值见 [布局预设](#layout)。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `appearance` | 材质外观 | `PopoverAppearance()` | 材质、背景、圆角、边框、阴影和抓手，见 [外观字段](#appearance)。 |
| `contentStyle` | 内容样式 | `PopoverContentStyle()` | 字体、颜色、对齐和内部间距，见 [内容样式字段](#titles)。 |
| `window` | 独立窗口配置 | `PopoverWindowConfiguration()` | 层级、叠加、key 与容器；创建时保存快照，见 [窗口字段](WindowPresentation.md#窗口配置)。 |
| `layout` | 面板布局 | `PopoverLayout()` | 位置、尺寸、外部边距及区域避让，见 [布局字段](#layout)。 |
| `animation` | 展示与关闭动画 | `.slide(.bottom)` | 时长、阻尼与隐藏端点，见 [动画字段](#animation)。 |
| `showsBackdrop` | 显示遮罩 | `true` | 控制外部背景遮罩的视觉显示。 |
| `dismissOnBackdropTap` | 外部点击关闭 | `true` | 不穿透时点击外部请求关闭；输入框预设为 false。 |
| `allowsEventPenetration` | 外部触摸穿透 | `false` | 将面板外部触摸交给底层页面或窗口。 |
| `autoHideWhenPenetrated` | 穿透后关闭 | `false` | 穿透模式下在真实外部点击结束后请求关闭。 |
| `allowsDragToDismiss` | 启用拖拽关闭 | `true` | 拖拽总开关；居中预设默认 false。 |
| `allowedSwipeDirections` | 允许关闭方向 | `.automatic` | 支持物理方向组合或按面板位置自动选择。 |
| `swipeThreshold` | 关闭阈值 | 100 点 | 用沿关闭方向的投影距离判断，见 [滑动说明](#swipe)。 |
| `respectsReduceMotion` | 跟随减弱动态效果 | `true` | 系统开启减弱动态效果时使用短时淡入淡出。 |
| `respectsReduceTransparency` | 跟随降低透明度 | `true` | 系统开启降低透明度时将内置材质回退为纯色。 |
| `scrollsOverflow` | 超高内容滚动 | `true` | 内容超过可用高度时提供滚动；自管滚动内容可关闭。 |

### 13.2 常用组件属性

以下属性直接位于 `BonePopoverView`，不在 `configuration` 中。回调与展示状态见 [回调字段](#lifecycle)。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `configuration` | 整体配置 | `.centerDialog` | 无配置初始化时的预设；显式传入配置时使用调用方的值。 |
| `baseView` | 内容容器 | 透明 `UIView` | 自定义控件的容器，其 bounds 为内容区域；面板外壳与背景不在这里，层级见 [11.1](#extension)。 |
| `customBackgroundView` | 自定义材质背景 | `nil` | 设置后替换内置材质；设回 nil 恢复 appearance。 |
| `reservedRegionProvider` | 自定义保留区域 | `nil` | 返回展示宿主局部坐标中的排除矩形；nil 时使用系统查询。 |
| `preferredContentSize` | 明确内容尺寸 | `.zero` | 高度大于 0 时优先用于内容测量，结果仍受布局空间限制。 |
| `popupType` | 位置与动画快捷设置 | `.alert` | 设为 alert、sheet、fadeIn 时映射对应位置或动画，不替代完整配置。 |
| `key` | 实例标识 | 实例 UUID 字符串 | 只读；同一实例重显时保持稳定，每次展示另有内部会话身份。 |
| `isShowKeyboard` | 键盘可见状态 | `false` | 只读；当前弹窗关联的键盘是否可见。 |
| `keyboardFrameEnd` | 键盘结束矩形 | `.zero` | 只读；键盘通知中的屏幕坐标矩形。 |

### 13.3 Alert 便利属性

以下属性直接位于 `BoneAlertView`，可在展示前或显示期间修改；整份替换 configuration 会覆盖映射到配置中的值。

| 字段 | 名称 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `titleAlignment` | 标题对齐 | `.left` | 直接读写 `contentStyle.titleAlignment`；操作列表也提供同名属性。 |
| `buttonLayout` | 按钮排列 | `.automatic` | 直接读写 `contentStyle.buttonLayout`。 |
| `horizontalMargin` | 左右外边距 | 32 点 | 同时设置左右外边距；读取时返回左侧值。 |
| `maximumSize` | 最大面板尺寸 | 420 × 600 点 | 同时设置面板最大宽高。 |
| `keyboardType` | 输入键盘类型 | `.default` | 映射输入预设的 UITextField 键盘类型。 |
| `text` | 输入内容 | 空字符串 | 读取或设置输入框文字，可预填初始值。 |

<a id="faq"></a>

## 14. Demo、迁移与常见问题

### 14.1 Demo 怎么运行

打开 `Examples/BonePopoverDemo/BonePopoverDemo.xcodeproj`，选择可用 iPhone / iPad / Duo 目标运行。目录是相对于包根目录，共 24 个场景（编号 0～23）。

- 主页面：先选外观、动画，再进入确认、输入、操作列表等场景；默认操作列表（场景 2）使用 `BoneDrawerSheetView`。
- “底部操作列表变体”：原分组选择场景 18 与场景 20/21/22 展示同一组件的单选、多选、同分区拖动和固定高度滚动。
- “按钮旁菜单”（场景 23）：顶部按钮向下展开、底部按钮向上翻转；收藏即时切换、禁用项、分享/删除、材质切换及 24 项长菜单。可用 `--demo-home --demo-scene 23` 直接进入。
- “标题对齐”：选择左、中、右对齐后打开内置弹窗。
- “自定义字体与间距”：预览 Alert 的字体、内边距与段落/按钮间距。
- “即时调整内容样式”（场景 13）：在 `BoneDrawerSheetView` 内即时调整行字体、行高和表头/列表间距，再切回默认值。
- “玻璃遮罩”（场景 19）：在 `BoneDrawerSheetView` 上预览压暗与玻璃虚化。
- “关闭交互”：设置背景、外部点击、穿透、方向与 50 / 100 / 200 点阈值。
- “交互方案”：快速选择透明外部关闭、穿透不关闭、穿透并关闭、四向滑动、仅左滑和高阈值。
- “底层点击次数”：确认同一次穿透点击确实传给了底层页面。
- “多窗口展示”：切换双业务 Window，验证自动/固定层级、乱序关闭、输入与 key 恢复、穿透计数、导航及第二 Scene；测试启动参数为 `--window-demo`。
- “Toast 顶部长条 / 底部长条 / 中间方块”：默认显示成功类型，2 秒后自动关闭；导航栏“Toast”菜单可选择成功、失败、提示、加载中，以及 1 / 2 / 3 / 5 秒或持续显示。显示期间切换类型/时长立即生效，也可以点击底层列表切换布局场景。
- 注入折叠场景：验证几何避让，不等同于硬件姿态检测。

项目使用 XcodeGen 配置，可在包根目录重新生成工程：

```sh
xcodegen generate --spec Examples/BonePopoverDemo/project.yml
```

### 14.2 常见问题

| 问题 | 先检查什么 |
| --- | --- |
| 弹窗没有出现 | 检查 `show` 返回值、宿主是否进入窗口、同一实例是否已展示；多 scene 使用显式宿主 |
| 居中弹窗不能滑动 | 同时设置 `allowsDragToDismiss = true` 和所需 `allowedSwipeDirections` |
| 背景透明但底层点不了 | 透明只控制视觉；需要操作底层时开启 `allowsEventPenetration` |
| 开穿透后不自动关闭 | 检查 `autoHideWhenPenetrated`，不要只改 `dismissOnBackdropTap` |
| 设置了拦截但确认 / 取消仍关闭 | 内置按钮使用直接关闭，不走 `shouldDismiss`，见第 10 节 |
| 玻璃像普通模糊 | 核对构建 SDK、运行系统、降低透明度设置、业务背景是否不透明及祖先是否裁切 |
| 内容顶部或侧边留白异常 | 自定义内容是否重复应用安全区到 layout margins；用局部 bounds 布局 |
| 窄屏、折叠后按钮超出 | 检查业务固定宽度，使用 `baseView.bounds`、可用尺寸或 Auto Layout |
| 字体、颜色或对齐改了又恢复 | 用 `configuration.contentStyle` 设置；直接改 label 会被后续样式刷新覆盖，整份替换 `configuration` 也会重置样式 |
| 旧操作列表类型编译失败 | `BoneActionSheetView` / `PopoverAction` 已删除，按 [迁移表](Migration.md#action-sheet-migration) 改为 `BoneDrawerSheetView` 与 `addButton(text:...)` |
| 加了单选或多选却没有确定按钮 | 显式设置 `showsConfirmButton = true` 并注册 `selectAction`；右侧按钮默认隐藏 |
| 操作列表行字体变大后重叠 | 同时调整 `sheetConfig.fontSize` 和 `cellHeight`；行高固定，不使用 Alert 的 buttonFont 或自动行高 |
| 开启玻璃遮罩却没有模糊 | 检查 `showsBackdrop = true`、`appearance.backdropGlass = true` 及系统降低透明度设置；不透明度为 0 仍可显示模糊 |
| `swift test` 提示找不到 UIKit | macOS 目标无法运行 UIKit 测试，使用 iOS destination 的 `xcodebuild test` |

### 14.3 接入已有项目

从其他弹窗实现切换时，按页面选择内置预设、自定义内容或子类，并确认展示范围、尺寸测量与回调时机。具体映射见 [迁移说明](Migration.md)。独立窗口的层级、导航与 Scene 行为见 [窗口说明](WindowPresentation.md)。

### 14.4 已验证到什么程度

`v0.4.1` 在 iOS 26 验证了玻璃交互开关、从按钮长出的 morph、收回与展示范围的窗口托管测试，菜单 Demo UI **8/8** 通过，核心回归仅剩已记录的 Toast 间距基线失败，Swift 6 / iOS 15 部署目标类型检查通过。结果见 [交互动画与展示范围验证记录](Validation.md#glass-motion-scope)。

`v0.3.0` 在 iOS 26.0 验证了 5 项菜单 UI 用例，在 iOS 18.6 验证了导航菜单回退。完整回归结果与 Toast 基线对照见 [原生导航菜单验证记录](Validation.md#navigation-menu)。

`v0.2.0` 的菜单独立 Window 测试和真机 Demo 构建、安装、启动结果见 [按钮旁菜单验证记录](Validation.md#menu)。

这些记录不表示所有系统版本和实体设备都完成验收。Duo 模拟器支持第二 Scene 激活，但系统拒绝主动销毁，相关阶段明确跳过，不能代替 iPad 的销毁隔离结果。iOS 15 没有实际运行验证；实体 Duo 全姿态、全部 iPadOS 窄分屏组合和完整辅助功能人工验收尚未完成。此前 iOS 27.1 连续输入后点击问题已纳入回归，最近记录未复现，不再列为当前阻塞；历史根因仍未获证明。原组件分布见 [项目清单](Inventory.md)。
