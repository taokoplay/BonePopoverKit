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
    func testWindowMenuRunsAnchorMorphEntranceAnimation() throws {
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
        menu.configuration.animation = .morph(0.5, duration: 1.0)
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
        XCTAssertEqual(surface.alpha, 1, accuracy: 0.01)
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
