import XCTest
@testable import BonePopoverKit

/// 默认展示范围：非穿透弹层覆盖导航栏与标签栏，点击它们只收起；显式 `.page` 与穿透模式仍挂内容页。
final class PopoverDefaultScopeWindowTests: XCTestCase {
    @MainActor
    private func makeSource() throws -> (scene: UIWindowScene, source: UIWindow,
                                         tabs: UITabBarController, page: UIViewController) {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let page = UIViewController()
        page.view.backgroundColor = .systemBackground
        page.navigationItem.leftBarButtonItem = UIBarButtonItem(title: "返回", style: .plain,
                                                               target: nil, action: nil)
        page.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "搜索", style: .plain,
                                                                target: nil, action: nil)
        let navigation = UINavigationController(rootViewController: page)
        let tabs = UITabBarController()
        tabs.viewControllers = [navigation]
        source.rootViewController = tabs
        source.makeKeyAndVisible()
        tabs.view.layoutIfNeeded()
        return (scene, source, tabs, page)
    }

    @MainActor
    private func navigationBarCenter(in tabs: UITabBarController, to view: UIView) throws -> CGPoint {
        let navigation = try XCTUnwrap(tabs.viewControllers?.first as? UINavigationController)
        let bar = navigation.navigationBar
        return bar.convert(CGPoint(x: bar.bounds.midX, y: bar.bounds.midY), to: view)
    }

    @MainActor
    private func tabBarCenter(in tabs: UITabBarController, to view: UIView) -> CGPoint {
        let bar = tabs.tabBar
        return bar.convert(CGPoint(x: bar.bounds.midX, y: bar.bounds.minY + 10), to: view)
    }

    /// 导航栏里的真实按钮中心；用按钮而不是空白处，验证「导航按钮能否被点到」。
    @MainActor
    private func navigationButtonCenter(in tabs: UITabBarController, to view: UIView) throws -> CGPoint {
        let navigation = try XCTUnwrap(tabs.viewControllers?.first as? UINavigationController)
        func collect(_ current: UIView) -> [UIButton] {
            ((current as? UIButton).map { [$0] } ?? []) + current.subviews.flatMap { collect($0) }
        }
        let buttons = collect(navigation.navigationBar).filter { !$0.isHidden && $0.alpha > 0.01 }
        let button = try XCTUnwrap(buttons.first, "导航栏应有可点击按钮")
        return button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: view)
    }

    @MainActor
    private func isBackdrop(_ view: UIView?, of host: PopoverHostView) -> Bool {
        guard let view else { return false }
        return view === host.backdrop || view.isDescendant(of: host.backdrop)
    }

    @MainActor
    func testEveryBuiltInPresetDefaultsToWindowScope() {
        XCTAssertEqual(PopoverConfiguration().presentationScope, .window)
        for preset in [PopoverConfiguration.bottomSheet, .centerDialog, .menu,
                       .topBanner, .sidePanel] {
            XCTAssertEqual(preset.presentationScope, .window)
        }
        XCTAssertEqual(BoneAlertView(title: "标题", message: "正文") {}.configuration.presentationScope, .window)
        XCTAssertEqual(BoneAlertView(title: "标题", placeholder: "占位") { _ in }.configuration.presentationScope, .window)
        XCTAssertEqual(BoneDrawerSheetView(title: "操作列表").configuration.presentationScope, .window)
        XCTAssertEqual(BoneMenuView(anchorView: UIButton()).configuration.presentationScope, .window)
        // Toast 走穿透，展示范围不参与；关闭穿透后与其他弹层一致覆盖窗口。
        XCTAssertEqual(BoneToastView(message: "提示").configuration.presentationScope, .window)
    }

    @MainActor
    func testAlertShownFromPageCoversNavigationBarAndTabBar() throws {
        let (scene, source, tabs, page) = try makeSource()
        defer { source.isHidden = true }
        let alert = BoneAlertView(title: "删除书签", message: "删除后无法恢复。") {}
        XCTAssertTrue(alert.show(from: page, animated: false))
        defer { alert.dismissPopover(animated: false) }
        let host = try XCTUnwrap(alert.presentationHost)
        let overlay = try XCTUnwrap(host.window)
        host.layoutIfNeeded()
        XCTAssertFalse(overlay === source)
        XCTAssertTrue(overlay.windowScene === scene)
        XCTAssertTrue(overlay.isKeyWindow, "默认 takeAndRestore：需要键盘的确认框接管 key，关闭后恢复")
        XCTAssertEqual(host.frame, overlay.bounds)
        XCTAssertEqual(overlay.bounds, scene.coordinateSpace.bounds, "弹层宿主铺满整个业务窗口")
        XCTAssertFalse(alert.parent === page)
        XCTAssertFalse(host.isDescendant(of: source))

        // 导航栏与标签栏上的点现在落在弹层窗口的遮罩上，不再到达返回、搜索或标签按钮。
        let navHit = overlay.hitTest(try navigationButtonCenter(in: tabs, to: overlay), with: nil)
        XCTAssertTrue(isBackdrop(navHit, of: host), "导航栏按钮应被弹层拦截，实际命中 \(String(describing: navHit))")
        XCTAssertTrue(isBackdrop(overlay.hitTest(try navigationBarCenter(in: tabs, to: overlay), with: nil), of: host),
                      "导航栏空白处同样被遮罩拦截")
        let tabHit = overlay.hitTest(tabBarCenter(in: tabs, to: overlay), with: nil)
        XCTAssertTrue(isBackdrop(tabHit, of: host), "标签栏点击应被弹层拦截，实际命中 \(String(describing: tabHit))")
        // 遮罩只压暗内容页之外的区域也要覆盖标签栏：宿主安全区不再包含标签栏。
        XCTAssertLessThan(host.safeAreaInsets.bottom, tabs.tabBar.frame.height)

        alert.dismissPopover(animated: false)
        XCTAssertTrue(overlay.isHidden)
        XCTAssertTrue(source.isKeyWindow, "关闭后 key 交还给业务窗口")
        XCTAssertTrue(PopoverWindowCoordinator.shared.sessions(in: scene).isEmpty)
    }

    @MainActor
    func testExplicitPageScopeKeepsChromeInteractive() throws {
        let (scene, source, tabs, page) = try makeSource()
        defer { source.isHidden = true }
        let alert = BoneAlertView(title: "标题", message: "正文") {}
        alert.configuration.presentationScope = .page
        XCTAssertTrue(alert.show(from: page, animated: false))
        defer { alert.dismissPopover(animated: false) }
        let host = try XCTUnwrap(alert.presentationHost)
        host.layoutIfNeeded()
        XCTAssertTrue(host.window === source)
        XCTAssertTrue(host.superview === page.view)
        XCTAssertTrue(alert.parent === page)
        XCTAssertTrue(source.isKeyWindow)
        XCTAssertTrue(PopoverWindowCoordinator.shared.sessions(in: scene).isEmpty, "页面模式不创建弹窗窗口")

        let navigation = try XCTUnwrap(tabs.viewControllers?.first as? UINavigationController)
        let navHit = source.hitTest(try navigationButtonCenter(in: tabs, to: source), with: nil)
        XCTAssertNotNil(navHit)
        XCTAssertFalse(navHit === host || navHit?.isDescendant(of: host) == true,
                       "页面模式下导航栏按钮仍直接接收点击，实际命中 \(String(describing: navHit))")
        XCTAssertTrue(navHit?.isDescendant(of: navigation.navigationBar) == true,
                      "点击应落在导航栏自身")
        let tabHit = source.hitTest(tabBarCenter(in: tabs, to: source), with: nil)
        XCTAssertNotNil(tabHit)
        XCTAssertFalse(tabHit === host || tabHit?.isDescendant(of: host) == true,
                       "页面模式下标签栏仍直接接收点击")
    }

    @MainActor
    func testBottomSheetIgnoresPageSafeAreaAndCoversTabBar() throws {
        let (_, source, tabs, page) = try makeSource()
        defer { source.isHidden = true }
        let sheet = BoneDrawerSheetView(title: "操作列表")
        sheet.addButton(text: "分享")
        XCTAssertTrue(sheet.show(from: page, animated: false))
        defer { sheet.dismissPopover(animated: false) }
        let host = try XCTUnwrap(sheet.presentationHost)
        host.layoutIfNeeded()
        XCTAssertEqual(host.frame, host.window?.bounds)
        XCTAssertFalse(host.window === source)
        XCTAssertLessThan(host.safeAreaInsets.bottom, tabs.tabBar.frame.height,
                          "窗口模式只避让系统安全区，标签栏区域由抽屉覆盖")
        let overlay = try XCTUnwrap(host.window)
        XCTAssertTrue(isBackdrop(overlay.hitTest(tabBarCenter(in: tabs, to: overlay), with: nil), of: host)
            || host.containsPanel(tabBarCenter(in: tabs, to: host)))

        let pageSheet = BoneDrawerSheetView(title: "操作列表")
        pageSheet.addButton(text: "分享")
        pageSheet.configuration.presentationScope = .page
        XCTAssertTrue(pageSheet.show(from: page, animated: false))
        defer { pageSheet.dismissPopover(animated: false) }
        let pageHost = try XCTUnwrap(pageSheet.presentationHost)
        pageHost.layoutIfNeeded()
        XCTAssertTrue(pageHost.window === source)
        XCTAssertGreaterThanOrEqual(pageHost.safeAreaInsets.bottom, host.safeAreaInsets.bottom,
                                    "页面模式沿用内容页安全区，窗口模式只避让系统安全区")
        let pageTabHit = source.hitTest(tabBarCenter(in: tabs, to: source), with: nil)
        XCTAssertFalse(pageTabHit === pageHost || pageTabHit?.isDescendant(of: pageHost) == true,
                       "页面模式下标签栏仍直接接收点击")
    }

    @MainActor
    func testWindowScopeCoversScreenEdgeWithoutPausingNavigationGesture() throws {
        let (_, source, tabs, _) = try makeSource()
        defer { source.isHidden = true }
        let navigation = try XCTUnwrap(tabs.viewControllers?.first as? UINavigationController)
        let detail = UIViewController()
        navigation.pushViewController(detail, animated: false)
        navigation.view.layoutIfNeeded()
        let edge = try XCTUnwrap(navigation.interactivePopGestureRecognizer)
        XCTAssertTrue(edge.isEnabled)

        let alert = BoneAlertView(title: "标题", message: "正文") {}
        XCTAssertTrue(alert.show(from: detail, animated: false))
        defer { alert.dismissPopover(animated: false) }
        let host = try XCTUnwrap(alert.presentationHost)
        let overlay = try XCTUnwrap(host.window)
        host.layoutIfNeeded()
        XCTAssertTrue(edge.isEnabled, "窗口模式不改导航手势开关，由弹层窗口盖住屏幕边缘")
        let edgeHit = overlay.hitTest(CGPoint(x: 1, y: overlay.bounds.midY), with: nil)
        XCTAssertTrue(isBackdrop(edgeHit, of: host), "边缘滑动的触点落在弹层窗口上，到不了导航控制器")
        XCTAssertEqual(navigation.viewControllers.count, 2, "展示弹层不改变返回栈")
    }

    @MainActor
    func testToastStaysOnPageWhilePenetratingAndCoversWindowWhenBlocking() throws {
        let (scene, source, _, page) = try makeSource()
        defer { source.isHidden = true }
        let toast = BoneToastView(message: "已保存")
        XCTAssertTrue(toast.show(from: page, animated: false))
        defer { toast.dismissPopover(animated: false) }
        XCTAssertTrue(toast.presentationHost?.window === source, "穿透 Toast 不建窗口")
        XCTAssertTrue(toast.presentationHost?.superview === page.view)
        XCTAssertTrue(source.isKeyWindow)
        XCTAssertTrue(PopoverWindowCoordinator.shared.sessions(in: scene).isEmpty)
        toast.dismissPopover(animated: false)

        let blocking = BoneToastView(message: "处理中", duration: 0)
        blocking.configuration.allowsEventPenetration = false
        XCTAssertTrue(blocking.show(from: page, animated: false))
        defer { blocking.dismissPopover(animated: false) }
        let overlay = try XCTUnwrap(blocking.presentationHost?.window)
        XCTAssertFalse(overlay === source)
        XCTAssertEqual(overlay.bounds, scene.coordinateSpace.bounds, "关闭穿透的 Toast 同样覆盖整个窗口")
    }
}
