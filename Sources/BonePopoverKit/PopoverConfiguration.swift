import UIKit

/// Appearance is independent of placement and animation. All cases work on iOS 15+.
@MainActor
public struct PopoverAppearance {
    public enum Material {
        case solid
        case blur(UIBlurEffect.Style)
        /// Native UIGlassEffect on iOS 26+, system material on earlier releases.
        case liquidGlass
        /// Liquid Glass when available, otherwise the classic solid surface.
        case automatic
    }

    public var material: Material = .automatic
    public var backgroundColor: UIColor = .secondarySystemBackground
    public var tintColor: UIColor? = nil
    /// iOS 26 液态玻璃是否响应触摸：开启后玻璃随手指按压形变并流动光泽。
    /// 关闭时保留静态玻璃材质；更早的系统没有该能力，忽略此开关。
    public var interactiveLiquidGlass: Bool = true
    public var cornerRadius: CGFloat = 24
    public var borderColor: UIColor = .separator
    public var borderWidth: CGFloat = 0
    public var shadowColor: UIColor = .black
    public var shadowOpacity: Float = 0.16
    /// 应用圆角的角集合，映射 CALayer.maskedCorners；默认四角。
    /// 底部 sheet 通常只圆顶部两角，可通过该字段实现阅读器样式的非对称圆角。
    public var maskedCorners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner,
                                             .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    public var shadowRadius: CGFloat = 24
    public var shadowOffset = CGSize(width: 0, height: 8)
    /// Native glass supplies its own rim and shadow. Enable only to add the
    /// custom shadow settings above on top of that system rendering.
    public var addsShadowToLiquidGlass: Bool = false
    public var backdropColor: UIColor = .black
    public var backdropOpacity: CGFloat = 0.32
    /// 遮罩是否叠加玻璃模糊，把身后内容虚化。默认 `false`，只压暗，与旧版本一致。
    /// 与 `backdropOpacity` 独立：开玻璃后仍可把不透明度设为 0，得到纯模糊遮罩。
    public var backdropGlass: Bool = false
    /// 玻璃遮罩的模糊材质；默认系统超薄材质，`backdropGlass` 为 `false` 时不起作用。
    public var backdropGlassStyle: UIBlurEffect.Style = .systemUltraThinMaterial
    public var showsGrabber: Bool = false

    public init() {}

    public static var classic: Self {
        var value = Self()
        value.material = .solid
        value.cornerRadius = 16
        return value
    }

    public static var frosted: Self {
        var value = Self()
        value.material = .blur(.systemMaterial)
        return value
    }

    public static var liquidGlass: Self {
        var value = Self()
        value.material = .liquidGlass
        return value
    }
}

/// 非穿透弹层的展示范围。
public enum PopoverPresentationScope: Sendable {
    /// 覆盖整个业务窗口，包含导航栏与标签栏；外部点击由弹层拦截或关闭。
    case window
    /// 只覆盖当前内容页；导航栏与标签栏仍可交互，外部点击也会落到它们身上。
    case page
}

public enum PopoverPlacement: Sendable {
    case bottom, center, top, leading, trailing
    /// Attach to anchorRect, preferring the space below the source.
    case anchored
}

public enum PopoverDimension: Sendable {
    case content
    case fixed(CGFloat)
    case fraction(CGFloat)
    case fill
}

public enum PopoverRegionPreference: Sendable {
    /// Prefer the trailing/bottom pane when two panes have comparable space.
    case automatic
    case largest, leading, trailing, top, bottom
}

/// Geometry is always expressed in the presenting container's coordinate space.
public struct PopoverLayout {
    public var placement: PopoverPlacement = .bottom
    public var width: PopoverDimension = .fill
    public var height: PopoverDimension = .content
    public var maximumWidth: CGFloat = 560
    public var maximumHeight: CGFloat = .greatestFiniteMagnitude
    public var margins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    public var regionPreference: PopoverRegionPreference = .automatic
    /// A source point selects the usable pane closest to the source.
    public var anchorPoint: CGPoint? = nil
    /// Source rectangle in the presenting container's coordinates, used by .anchored.
    /// A valid rectangle's midpoint takes precedence over anchorPoint when selecting a pane.
    public var anchorRect: CGRect? = nil
    /// Gap from the source; negative values become zero and nonfinite values use 8.
    public var anchorSpacing: CGFloat = 8
    public var avoidsKeyboard: Bool = true
    public var avoidsReservedRegions: Bool = true

    public init() {}
}

@MainActor
public struct PopoverConfiguration {
    public var appearance = PopoverAppearance()
    /// 内置确认框、输入框、操作列表和 Toast 的统一字体、颜色、对齐及内部间距。
    /// 显示期间可修改；面板外部留白和最大尺寸由 layout 单独控制。
    public var contentStyle = PopoverContentStyle()
    /// 界面样式覆盖，默认 `.unspecified` 跟随宿主与系统，行为与旧版本一致。
    /// 需要固定浅色/深色的读者弹层时设为 `.light` / `.dark`。
    public var interfaceStyle: UIUserInterfaceStyle = .unspecified
    /// 独立窗口的创建选项；每次展示保存快照，页面模式不使用这些选项。
    public var window = PopoverWindowConfiguration()
    /// 默认 `.window`：非穿透弹层在源业务窗口之上展示，覆盖导航栏与标签栏，点击它们只收起弹层。
    /// 需要保持导航栏、标签栏可交互，或依赖内容页 `additionalSafeAreaInsets` 时显式设为 `.page`。
    /// 穿透模式（如 Toast）始终挂载在内容页，不受该字段影响。
    public var presentationScope: PopoverPresentationScope = .window
    public var layout = PopoverLayout()
    public var animation = PopoverAnimation.slide(.bottom)
    /// Controls the dimming color only, independently of outside touch handling.
    public var showsBackdrop = true
    public var dismissOnBackdropTap = true
    /// Let touches outside the panel reach controls in the presenting container.
    public var allowsEventPenetration = false
    /// In penetration mode, also request dismissal after an outside tap ends.
    /// This is independent of dismissOnBackdropTap, which applies to blocked taps.
    public var autoHideWhenPenetrated = false
    public var allowsDragToDismiss = true
    /// Physical directions; .automatic follows placement (all four for center/anchored).
    public var allowedSwipeDirections: PopoverSwipeDirection = .automatic
    /// Projected travel in points needed to dismiss; release velocity contributes
    /// 0.15 seconds of travel. A slow drag must cross this distance.
    public var swipeThreshold: CGFloat = 100
    public var respectsReduceMotion = true
    public var respectsReduceTransparency = true
    /// Content larger than the available pane remains reachable by scrolling.
    public var scrollsOverflow = true

    public init() {}

    public static var bottomSheet: Self {
        var value = Self()
        // 阅读器默认样式：纯色表面、圆角 16 仅顶部两角、全宽贴底，
        // 默认无背景遮罩、无抓手、无阴影，0.15 秒从底部滑入；标题默认居中。
        value.appearance.material = .solid
        value.appearance.backgroundColor = .systemBackground
        value.appearance.cornerRadius = 16
        value.appearance.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        value.appearance.shadowOpacity = 0
        value.appearance.showsGrabber = false
        value.showsBackdrop = false
        value.contentStyle.titleAlignment = .center
        value.layout.margins = .zero
        value.animation = .slide(.bottom, duration: 0.15)
        return value
    }

    public static var centerDialog: Self {
        var value = Self()
        value.layout.placement = .center
        value.layout.maximumWidth = 420
        value.animation = .scale
        value.allowsDragToDismiss = false
        return value
    }

    public static var menu: Self {
        var value = Self()
        value.layout.placement = .anchored
        value.layout.width = .fixed(260)
        value.layout.maximumWidth = 320
        value.layout.height = .content
        value.layout.margins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        value.appearance.material = .automatic
        value.appearance.backgroundColor = .secondarySystemBackground
        value.appearance.cornerRadius = 14
        value.appearance.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner,
                                          .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        value.appearance.shadowOpacity = 0.16
        value.appearance.shadowRadius = 16
        value.appearance.shadowOffset = CGSize(width: 0, height: 6)
        value.appearance.showsGrabber = false
        value.showsBackdrop = false
        value.allowsDragToDismiss = false
        value.scrollsOverflow = true
        // 与全局默认一致，显式声明：菜单是窗口级弹层，点击导航栏和标签栏也只收起菜单。
        value.presentationScope = .window
        // 从来源按钮的位置放大展开，接近系统玻璃菜单的观感，避免 0.96 缩放几乎看不出动画。
        value.animation = .morph(0.6, duration: 0.28, dampingRatio: 0.86)
        value.contentStyle.contentInsets = .zero
        value.contentStyle.titleFont = .systemFont(ofSize: 13, weight: .semibold)
        value.contentStyle.titleColor = .secondaryLabel
        value.contentStyle.titleAlignment = .natural
        value.contentStyle.buttonFont = .systemFont(ofSize: 17)
        return value
    }

    public static var topBanner: Self {
        var value = Self()
        value.layout.placement = .top
        value.appearance.backdropOpacity = 0.12
        value.animation = .slide(.top)
        return value
    }

    public static var sidePanel: Self {
        var value = Self()
        value.layout.placement = .trailing
        value.layout.maximumWidth = 400
        value.layout.height = .fill
        value.animation = .slide(.trailing)
        return value
    }
}
