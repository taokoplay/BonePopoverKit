import XCTest
@testable import BonePopoverKit

/// 公开的 `PopoverCircleButton`：与操作列表/抽屉关闭按钮同一套外观，可被自定义 sheet 表头复用。
@MainActor
final class PopoverCircleButtonTests: XCTestCase {
    /// 玻璃路径（iOS 26+）与回退路径的上下内边距差；只用于比较相对位置。
    private func verticalShift(_ button: UIButton) -> CGFloat {
        if let insets = button.configuration?.contentInsets {
            return insets.top - insets.bottom
        }
        return button.contentEdgeInsets.top - button.contentEdgeInsets.bottom
    }

    private func horizontalInsets(_ button: UIButton) -> (leading: CGFloat, trailing: CGFloat) {
        if let insets = button.configuration?.contentInsets {
            return (insets.leading, insets.trailing)
        }
        return (button.contentEdgeInsets.left, button.contentEdgeInsets.right)
    }

    private func displayedImage(_ button: UIButton) -> UIImage? {
        button.configuration?.image ?? button.image(for: .normal)
    }

    func testCloseConvenienceInitializerMatchesBuiltInCloseButton() {
        var style = PopoverContentStyle()
        style.titleColor = .systemBlue
        let button = PopoverCircleButton(closeButtonStyle: style)
        XCTAssertEqual(button.semanticRole, .close)
        XCTAssertEqual(button.accessibilityIdentifier, "drawer-close")
        XCTAssertEqual(button.accessibilityLabel, "关闭")
        XCTAssertNotNil(displayedImage(button), "默认显示内置向下箭头")
        XCTAssertEqual(verticalShift(button), 3, accuracy: 0.01, "箭头应比几何中心低 1.5 点")
        XCTAssertEqual(button.tintColor, .systemBlue)
    }

    func testCustomIconIsCenteredWhileStyleImageStillApplies() {
        let button = PopoverCircleButton(content: .icon(UIImage(systemName: "xmark")))
        XCTAssertEqual(verticalShift(button), 0, accuracy: 0.01, "业务图标不额外下移")

        var style = PopoverContentStyle()
        style.closeButtonImage = UIImage(systemName: "minus")
        let styled = PopoverCircleButton(content: .icon(nil), style: style)
        XCTAssertNotNil(displayedImage(styled))
        XCTAssertEqual(verticalShift(styled), 0, accuracy: 0.01, "样式替换的图标同样保持居中")
    }

    func testTitleContentUsesWiderInsetsAndSemiboldFont() {
        let button = PopoverCircleButton(content: .title("确定"))
        XCTAssertEqual(horizontalInsets(button).leading, 14, accuracy: 0.01)
        XCTAssertEqual(horizontalInsets(button).trailing, 14, accuracy: 0.01)
        if let configuration = button.configuration {
            XCTAssertEqual(configuration.title, "确定")
        } else {
            XCTAssertEqual(button.title(for: .normal), "确定")
            XCTAssertEqual(button.titleLabel?.font.pointSize ?? 0, 14, accuracy: 0.01)
            XCTAssertEqual(button.titleLabel?.font.fontDescriptor.symbolicTraits.contains(.traitBold), true)
        }
    }

    func testEffectiveCloseButtonSizeFallsBackForInvalidValues() {
        var style = PopoverContentStyle()
        XCTAssertEqual(style.effectiveCloseButtonSize, 40, accuracy: 0.01)
        style.closeButtonSize = 52
        XCTAssertEqual(style.effectiveCloseButtonSize, 52, accuracy: 0.01)
        for invalid in [CGFloat(0), -8, .nan, .infinity] {
            style.closeButtonSize = invalid
            XCTAssertEqual(style.effectiveCloseButtonSize, 40, accuracy: 0.01,
                           "非法 \(invalid) 应回退 40 点")
        }
    }

    func testAssigningContentStyleOrContentRepaintsImmediately() {
        let button = PopoverCircleButton()
        var style = PopoverContentStyle()
        style.titleColor = .systemRed
        button.contentStyle = style
        XCTAssertEqual(button.tintColor, .systemRed)

        button.content = .title("完成")
        if let configuration = button.configuration {
            XCTAssertEqual(configuration.title, "完成")
        } else {
            XCTAssertEqual(button.title(for: .normal), "完成")
        }
        button.content = .icon(nil)
        XCTAssertNotNil(displayedImage(button), "切回图标内容应重新显示关闭箭头")
    }

    func testStaticApplyStyleDressesAnExistingButton() {
        let button = UIButton(type: .system)
        var style = PopoverContentStyle()
        style.titleColor = .systemGreen
        PopoverCircleButton.applyStyle(button, style: style)
        XCTAssertEqual(button.tintColor, .systemGreen)
        XCTAssertNotNil(displayedImage(button))
        XCTAssertEqual(verticalShift(button), 3, accuracy: 0.01)

        PopoverCircleButton.applyStyle(button, style: style, title: "好")
        if let configuration = button.configuration {
            XCTAssertEqual(configuration.title, "好")
        } else {
            XCTAssertEqual(button.title(for: .normal), "好")
        }
    }

    func testSubclassCanExtendApplyStyle() {
        final class RecordingButton: PopoverCircleButton {
            var styles = 0
            override func applyStyle() {
                super.applyStyle()
                styles += 1
            }
        }
        let button = RecordingButton(content: .title("确定"))
        XCTAssertGreaterThanOrEqual(button.styles, 1)
        let before = button.styles
        button.content = .title("取消")
        XCTAssertEqual(button.styles, before + 1, "内容变化应通知子类重新绘制")
    }
}
