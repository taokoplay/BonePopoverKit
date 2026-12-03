import UIKit

/// 操作列表与抽屉共用的圆形按钮：iOS 26+ 液态玻璃胶囊，早期系统为标题色 8% 的圆形底色。
/// 面向自定义 `BoneDrawerSheetView` 子类或其他自绘面板：放进自己的表头、设置 `contentStyle`
/// 即可得到与内置关闭按钮完全一致的外观，包括内置向下箭头的大小、粗细与 1.5 点下移。
///
/// ```swift
/// let close = PopoverCircleButton(closeButtonStyle: sheet.configuration.contentStyle)
/// close.addAction(UIAction { [weak sheet] _ in sheet?.hidden() }, for: .touchUpInside)
/// ```
///
/// 内置关闭按钮的样式由 `contentStyle.closeButtonImage` / `titleColor` / `closeButtonSize` 决定；
/// 面板样式刷新时把同一份 `contentStyle` 赋给按钮即可同步，无需重复计算内边距。
@MainActor
open class PopoverCircleButton: UIButton {
    /// 按钮内容：`.icon(nil)` 使用样式里的 `closeButtonImage`，没有则用内置 `chevron.down`。
    public enum Content {
        case icon(UIImage?)
        case title(String)
    }

    /// 按钮语义；`.close` 会带上内置关闭按钮的辅助功能标签和 `drawer-close` 标识。
    public enum Role {
        case close
        case custom
    }

    /// 内置关闭按钮的辅助功能标签，与 `BoneDrawerSheetView` 默认值一致。
    public static var defaultCloseAccessibilityLabel: String {
        NSLocalizedString("关闭", comment: "Close popover sheet")
    }

    /// 当前内容；赋新值立即重新绘制。
    public var content: Content {
        didSet { applyStyle() }
    }

    /// 与宿主面板共享的内容样式；赋新值立即重新绘制。
    public var contentStyle: PopoverContentStyle {
        didSet { applyStyle() }
    }

    /// 按钮语义；初始化后由 SDK 维护，业务侧只读。
    /// 命名避开 iOS 26 `UIButton.role`，避免与系统属性冲突。
    public private(set) var semanticRole: Role

    /// 创建圆形按钮；默认内容为样式里的关闭箭头，与内置关闭按钮一致。
    /// `style` 传 nil 时使用 `PopoverContentStyle()` 的默认值。
    public init(content: Content = .icon(nil), style: PopoverContentStyle? = nil) {
        self.content = content
        self.contentStyle = style ?? PopoverContentStyle()
        self.semanticRole = .custom
        super.init(frame: .zero)
        applyStyle()
    }

    /// 创建与操作列表相同的关闭按钮：`drawer-close` 标识、默认「关闭」辅助功能标签。
    /// 命中区仍由调用方按 `contentStyle.closeButtonSize`（默认 40 点）约束。
    public convenience init(closeButtonStyle style: PopoverContentStyle? = nil) {
        self.init(content: .icon(nil), style: style)
        semanticRole = .close
        accessibilityIdentifier = "drawer-close"
        accessibilityLabel = Self.defaultCloseAccessibilityLabel
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(content:style:)") }

    /// 按当前 `content` 与 `contentStyle` 重新绘制按钮。
    /// 子类可重写以追加自己的处理，但应在末尾调用 `super.applyStyle()`。
    open func applyStyle() {
        switch content {
        case let .title(text):
            applyPopoverCircleButtonStyle(self, style: contentStyle, title: text)
        case let .icon(image):
            applyPopoverCircleButtonStyle(self, style: contentStyle, image: image)
        }
    }

    /// 把同一套圆形按钮外观套到已有的 `UIButton`（例如 IBOutlet 或子类自建按钮）上。
    /// 传 `title` 显示文字；不传时显示内置/样式指定的关闭箭头。
    public static func applyStyle(_ button: UIButton, style: PopoverContentStyle,
                                  title: String? = nil, image: UIImage? = nil) {
        applyPopoverCircleButtonStyle(button, style: style, title: title, image: image)
    }
}
