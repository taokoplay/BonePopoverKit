import XCTest
@testable import BonePopoverKit

/// 单元测试用合成尺寸的 `UIWindow(frame:)` 验证页面模式（`.page`）的布局、手势、包含关系与导航守卫；
/// 默认的 `.window` 展示范围由 `BonePopoverWindowTests` 在真实 Scene 中覆盖。
@MainActor
func pageScope<T: BonePopoverView>(_ popover: T) -> T {
    popover.configuration.presentationScope = .page
    return popover
}
