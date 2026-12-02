import XCTest
@testable import BonePopoverKit

final class PopoverMenuWindowTests: XCTestCase {
    @MainActor
    func testMenuConvertsSourceAnchorIntoItsOwnWindowAndReleasesWindowOnDismiss() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let presenter = UIViewController()
        source.rootViewController = presenter
        source.makeKeyAndVisible()
        presenter.view.layoutIfNeeded()
        let container = UIView(frame: CGRect(x: 32, y: 140, width: 280, height: 200))
        let button = UIButton(frame: CGRect(x: 16, y: 24, width: 100, height: 44))
        container.addSubview(button)
        presenter.view.addSubview(container)
        let menu = BoneMenuView(anchorView: button)
        menu.reservedRegionProvider = { _ in [] }
        menu.addItem(title: "分享")
        XCTAssertTrue(menu.show(over: source, animated: false))
        defer { menu.dismissPopover(animated: false); source.isHidden = true }
        let host = try XCTUnwrap(menu.presentationHost)
        let session = try XCTUnwrap(menu.windowSession)
        host.layoutIfNeeded()
        XCTAssertFalse(menu.view.window === source)
        XCTAssertTrue(menu.view.window?.windowScene === scene)
        let anchor = button.convert(button.bounds, to: host)
        XCTAssertEqual(host.panelFrame.minX, anchor.minX, accuracy: 1)
        XCTAssertEqual(host.panelFrame.minY, anchor.maxY + 8, accuracy: 1)
        menu.dismissPopover(animated: false)
        XCTAssertTrue(session.window.isHidden)
        XCTAssertNil(session.window.rootViewController)
        XCTAssertNil(menu.presentationHost)
        XCTAssertTrue(source.isKeyWindow)
        XCTAssertTrue(PopoverWindowCoordinator.shared.sessions(in: scene).isEmpty)
    }

    @MainActor
    func testMenuShownFromPageKeepsKeyWindowAndClosesWhenPageIsPopped() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let root = UIViewController()
        let presenter = UIViewController()
        let navigation = UINavigationController(rootViewController: root)
        navigation.pushViewController(presenter, animated: false)
        source.rootViewController = navigation
        source.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()

        let anchor = UIButton(frame: CGRect(x: 30, y: 130, width: 100, height: 44))
        presenter.view.addSubview(anchor)
        let menu = BoneMenuView(anchorView: anchor)
        menu.addItem(title: "分享")
        var dismissals = 0
        menu.shouldDismiss = { _ in false }
        defer { menu.dismissPopover(animated: false); source.isHidden = true }
        menu.notificationDismissComplete = { dismissals += 1 }

        XCTAssertTrue(menu.show(from: presenter, animated: false))
        let overlay = try XCTUnwrap(menu.view.window)
        XCTAssertFalse(overlay === source)
        XCTAssertTrue(source.isKeyWindow)
        XCTAssertEqual(navigation.viewControllers, [root, presenter])
        navigation.popViewController(animated: false)
        navigation.view.layoutIfNeeded()

        XCTAssertFalse(menu.isPresented)
        XCTAssertTrue(overlay.isHidden)
        XCTAssertNil(overlay.rootViewController)
        XCTAssertTrue(source.isKeyWindow)
        XCTAssertEqual(dismissals, 1)
    }
}

final class PopoverMenuWindowAnimationTests: XCTestCase {
    @MainActor
    func testScaleAnimationCanStillPivotOnAnchor() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let presenter = UIViewController()
        source.rootViewController = presenter
        source.makeKeyAndVisible()
        presenter.view.layoutIfNeeded()

        let anchor = UIButton(frame: CGRect(x: 30, y: 130, width: 100, height: 44))
        presenter.view.addSubview(anchor)
        let menu = BoneMenuView(anchorView: anchor)
        menu.addItem(title: "分享")
        // 只缩放的旧路径仍可用；.morph 现在走玻璃长出的过渡层，由 PopoverMorphAnimationTests 覆盖。
        menu.configuration.animation = PopoverAnimation(duration: 1.0, dampingRatio: 1,
                                                        scalesFromAnchor: true) { _, _, _ in
            PopoverVisualState(transform: .init(scaleX: 0.5, y: 0.5), opacity: 0)
        }
        defer { menu.dismissPopover(animated: false); source.isHidden = true }

        XCTAssertTrue(menu.show(over: source, animated: true))
        let host = try XCTUnwrap(menu.presentationHost)
        host.layoutIfNeeded()
        let surface = try XCTUnwrap(host.subviews.compactMap { $0 as? PopoverSurfaceView }.first)
        let anchorCenter = CGPoint(x: anchor.convert(anchor.bounds, to: host).midX,
                                  y: anchor.convert(anchor.bounds, to: host).midY)
        let panelCenter = CGPoint(x: host.panelFrame.midX, y: host.panelFrame.midY)
        let midway = expectation(description: "midway")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { midway.fulfill() }
        wait(for: [midway], timeout: 2)
        let presentation = try XCTUnwrap(surface.layer.presentation())
        let current = presentation.affineTransform()
        let scale = sqrt(abs(current.a * current.d - current.b * current.c))
        XCTAssertGreaterThan(scale, 0.5)
        XCTAssertLessThan(scale, 1)
        // 缩小时面板中心朝锚点靠近，而不是围绕自身中心收缩。
        XCTAssertEqual(current.tx, (1 - scale) * (anchorCenter.x - panelCenter.x), accuracy: 1)
        XCTAssertEqual(current.ty, (1 - scale) * (anchorCenter.y - panelCenter.y), accuracy: 1)

        let finished = expectation(description: "finished")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { finished.fulfill() }
        wait(for: [finished], timeout: 3)
        XCTAssertEqual(surface.transform, .identity)
    }

    @MainActor
    func testMenuScopeCoversWholeWindowAndPageScopeLeavesChrome() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let tab = UITabBarController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        tab.viewControllers = [navigation]
        source.rootViewController = tab
        source.makeKeyAndVisible()
        tab.view.layoutIfNeeded()
        let page = try XCTUnwrap(navigation.topViewController)
        let anchor = UIButton(frame: CGRect(x: 30, y: 130, width: 100, height: 44))
        page.view.addSubview(anchor)

        let menu = BoneMenuView(anchorView: anchor)
        menu.addItem(title: "分享")
        defer { menu.dismissPopover(animated: false); source.isHidden = true }
        XCTAssertEqual(menu.configuration.presentationScope, .window)
        XCTAssertTrue(menu.show(from: page, animated: false))
        let host = try XCTUnwrap(menu.presentationHost)
        XCTAssertEqual(host.window?.bounds, scene.coordinateSpace.bounds)
        XCTAssertFalse(host.window === source)

        menu.dismissPopover(animated: false)

        let pageScopeMenu = BoneMenuView(anchorView: anchor)
        pageScopeMenu.configuration.presentationScope = .page
        pageScopeMenu.addItem(title: "分享")
        XCTAssertTrue(pageScopeMenu.show(from: page, animated: false))
        defer { pageScopeMenu.dismissPopover(animated: false) }
        let pageHost = try XCTUnwrap(pageScopeMenu.presentationHost)
        XCTAssertTrue(pageHost.window === source)
        XCTAssertTrue(pageHost.superview === page.view)
    }
}

final class PopoverMorphAnimationTests: XCTestCase {
    @MainActor
    func testMorphGrowsGlassFromAnchorAndRevealsContentAfterItExpands() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let presenter = UIViewController()
        source.rootViewController = presenter
        source.makeKeyAndVisible()
        presenter.view.layoutIfNeeded()

        let anchor = UIButton(frame: CGRect(x: 40, y: 160, width: 120, height: 44))
        presenter.view.addSubview(anchor)
        let menu = BoneMenuView(anchorView: anchor)
        menu.addItem(title: "分享")
        menu.configuration.animation = .morph(0.6, duration: 1.2)
        defer { menu.dismissPopover(animated: false); source.isHidden = true }

        XCTAssertTrue(menu.show(over: source, animated: true))
        let host = try XCTUnwrap(menu.presentationHost)
        host.layoutIfNeeded()
        let surface = try XCTUnwrap(host.subviews.compactMap { $0 as? PopoverSurfaceView }.first)
        let blob = try XCTUnwrap(host.morphBlob, "morph 应从来源控件长出一块玻璃")
        // 属性动画立即把模型层写到终值，动画中的形状只能读 presentation 层。
        let start = expectation(description: "start")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { start.fulfill() }
        wait(for: [start], timeout: 2)
        let blobStart = try XCTUnwrap(blob.layer.presentation())
        XCTAssertGreaterThan(blobStart.cornerRadius, 18, "玻璃从按钮的胶囊形状开始")
        XCTAssertLessThan(blobStart.bounds.width, 220, "玻璃尚未长到面板宽度")
        let surfaceStart = try XCTUnwrap(surface.layer.presentation())
        XCTAssertLessThan(surfaceStart.opacity, 0.25, "玻璃展开前内容应先隐藏")

        let midway = expectation(description: "midway")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { midway.fulfill() }
        wait(for: [midway], timeout: 3)
        XCTAssertNotNil(host.morphBlob, "长到最终尺寸前过渡玻璃仍在")
        XCTAssertGreaterThan(try XCTUnwrap(surface.layer.presentation()).opacity, 0.2,
                             "玻璃接近最终尺寸后内容开始淡入")

        let finished = expectation(description: "finished")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { finished.fulfill() }
        wait(for: [finished], timeout: 3)
        XCTAssertNil(host.morphBlob, "动画结束后应移除过渡玻璃")
        XCTAssertEqual(surface.alpha, 1, accuracy: 0.02)
        XCTAssertEqual(surface.transform, .identity)
    }

    @MainActor
    func testMorphShrinksBackIntoAnchorOnDismissal() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let source = UIWindow(windowScene: scene)
        let presenter = UIViewController()
        source.rootViewController = presenter
        source.makeKeyAndVisible()
        presenter.view.layoutIfNeeded()
        let anchor = UIButton(frame: CGRect(x: 60, y: 200, width: 88, height: 44))
        presenter.view.addSubview(anchor)
        let menu = BoneMenuView(anchorView: anchor)
        menu.addItem(title: "分享")
        menu.configuration.animation = .morph(0.6, duration: 1.0)
        defer { menu.dismissPopover(animated: false); source.isHidden = true }

        XCTAssertTrue(menu.show(over: source, animated: false))
        let host = try XCTUnwrap(menu.presentationHost)
        host.layoutIfNeeded()
        menu.dismissPopover(animated: true)
        XCTAssertNotNil(host.morphBlob, "关闭时同样用一块玻璃收回按钮")

        let finished = expectation(description: "finished")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { finished.fulfill() }
        wait(for: [finished], timeout: 3)
        XCTAssertNil(host.morphBlob)
        XCTAssertFalse(menu.isPresented)
    }

    @MainActor
    func testMorphKeepsScaleFallbackForAnimationsWithoutMorph() {
        let animation = PopoverAnimation.scale(0.8)
        XCTAssertFalse(animation.morphsFromAnchor)
        XCTAssertTrue(PopoverAnimation.morph().morphsFromAnchor)
        XCTAssertTrue(PopoverAnimation.morph().scalesFromAnchor, "没有锚点时仍以面板中心缩放兜底")
    }
}
