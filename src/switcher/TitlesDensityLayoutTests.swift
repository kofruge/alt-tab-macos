import XCTest

final class TitlesDensityLayoutTests: XCTestCase {
    /// Approximate SF Pro single-line label heights measured for small/compressed point sizes.
    private func sampleLabelHeight(_ fontHeight: CGFloat) -> CGFloat {
        switch fontHeight {
        case 13.5: return 17
        case 13: return 16
        case 12: return 15
        case 11.5: return 14.5
        case 11: return 14
        case 10.5: return 13.5
        case 10: return 13
        default: return ceil(fontHeight * 1.25)
        }
    }

    // MARK: - String parsing

    func testParseAcceptsNumericAndNamedValuesCaseInsensitively() {
        XCTAssertEqual(TitlesDensityMode.parse("0"), .default)
        XCTAssertEqual(TitlesDensityMode.parse("1"), .more)
        XCTAssertEqual(TitlesDensityMode.parse("2"), .most)
        XCTAssertEqual(TitlesDensityMode.parse("default"), .default)
        XCTAssertEqual(TitlesDensityMode.parse("More"), .more)
        XCTAssertEqual(TitlesDensityMode.parse("  MOST \n"), .most)

        XCTAssertNil(TitlesDensityMode.parse(""))
        XCTAssertNil(TitlesDensityMode.parse("-1"))
        XCTAssertNil(TitlesDensityMode.parse("3"))
        XCTAssertNil(TitlesDensityMode.parse("compact"))
    }

    // MARK: - Notch and menu-bar safe usable frame

    func testSafeUsableFrameDoesNotDoubleSubtractVisibleMenuBar() {
        // 16" MBP with visible menu bar (38pt top) and visible bottom Dock (70pt bottom)
        let frame = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let visibleFrame = CGRect(x: 0, y: 70, width: 1728, height: 1009) // maxY = 1079
        let usable = TitlesDensityLayout.safeUsableFrame(
            frame: frame, visibleFrame: visibleFrame, safeAreaTopInset: 38, menuBarHeight: 24)
        XCTAssertEqual(usable, visibleFrame)
    }

    func testSafeUsableFrameReservesNotchAndMenuBarWhenMenuBarAutoHides() {
        // Notched 16" MBP with auto-hidden menu bar: visibleFrame == frame, safeAreaTopInset = 38
        let notchedFrame = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let notchedUsable = TitlesDensityLayout.safeUsableFrame(
            frame: notchedFrame, visibleFrame: notchedFrame, safeAreaTopInset: 38, menuBarHeight: 24)
        XCTAssertEqual(notchedUsable, CGRect(x: 0, y: 0, width: 1728, height: 1079))

        // Non-notched external display with auto-hidden menu bar + left Dock + negative Y origin
        let extFrame = CGRect(x: 1728, y: -200, width: 2560, height: 1440)
        let extVisible = CGRect(x: 1800, y: -200, width: 2488, height: 1440)
        let extUsable = TitlesDensityLayout.safeUsableFrame(
            frame: extFrame, visibleFrame: extVisible, safeAreaTopInset: 0, menuBarHeight: 24)
        XCTAssertEqual(extUsable, CGRect(x: 1800, y: -200, width: 2488, height: 1416))

        // Degenerate tiny display never produces negative height
        let tiny = CGRect(x: 0, y: 0, width: 100, height: 10)
        XCTAssertEqual(TitlesDensityLayout.safeUsableFrame(
            frame: tiny, visibleFrame: tiny, safeAreaTopInset: 38, menuBarHeight: 24).height, 0)
    }

    // MARK: - Uncompressed & edge-case behavior

    func testDefaultModeNeverCompressesEvenOnOverflow() {
        let result = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .default, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 100, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(result.maxHeightOnScreen, 0.96)
        XCTAssertEqual(result.windowPadding, 8)
        XCTAssertEqual(result.interCellPadding, 1)
        XCTAssertEqual(result.horizontalEdgeInset, 3)
        XCTAssertEqual(result.verticalEdgeInset, 3)
        XCTAssertEqual(result.highlightBorderWidth, 2)
        XCTAssertEqual(result.iconSize, 16)
        XCTAssertEqual(result.fontHeight, 12)
    }

    func testInvalidOrEmptyInputsReturnBaseMetrics() {
        for count in [0, -5] {
            let result = TitlesDensityLayout.resolve(
                TitlesDensityLayout.Input(
                    mode: .most, baseSize: .small, allowTypographyScaling: true,
                    visibleItemCount: count, usableScreenHeight: 1079, searchReservedHeight: 0),
                measureLabelHeight: sampleLabelHeight)
            XCTAssertEqual(result.verticalEdgeInset, 3)
            XCTAssertEqual(result.fontHeight, 12)
        }
        let zeroHeight = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 50, usableScreenHeight: 0, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(zeroHeight.verticalEdgeInset, 3)
        XCTAssertEqual(zeroHeight.fontHeight, 12)
    }

    func testShortListAndTallScreenStayUncompressed() {
        let shortList = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 20, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(shortList.maxHeightOnScreen, 0.96)
        XCTAssertEqual(shortList.windowPadding, 8)
        XCTAssertEqual(shortList.verticalEdgeInset, 3)
        XCTAssertEqual(shortList.iconSize, 16)
        XCTAssertEqual(shortList.fontHeight, 12)

        // 27" 1440p monitor minus 24pt menu bar = 1416pt usable height; 48 items fit uncompressed
        let tallDisplay = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 48, usableScreenHeight: 1416, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(tallDisplay.maxHeightOnScreen, 0.96)
        XCTAssertEqual(tallDisplay.windowPadding, 8)
        XCTAssertEqual(tallDisplay.verticalEdgeInset, 3)
        XCTAssertEqual(tallDisplay.iconSize, 16)
        XCTAssertEqual(tallDisplay.fontHeight, 12)
    }

    // MARK: - Progressive Stage 1 & Stage 2 compression

    func testProgressiveCompressionOn16InchDisplayReaches50And58WithoutFontShrink() {
        // 16" MBP (1117pt - 38pt notch = 1079pt): base fits 44 items.
        let at44 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 44, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(at44.maxHeightOnScreen, 0.96)
        XCTAssertEqual(at44.windowPadding, 8)

        // 46 items expands screen height and shrinks outer padding only, keeping 3pt cell insets.
        let at46 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 46, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(at46.maxHeightOnScreen, 0.99)
        XCTAssertEqual(at46.windowPadding, 4)
        XCTAssertEqual(at46.verticalEdgeInset, 3)
        XCTAssertEqual(at46.iconSize, 16)
        XCTAssertEqual(at46.fontHeight, 12)

        // 50 items fits in Stage 1 with zero font/icon shrinkage and intact horizontal insets.
        let at50 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 50, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(at50.maxHeightOnScreen, 0.99)
        XCTAssertEqual(at50.windowPadding, 4)
        XCTAssertEqual(at50.interCellPadding, 1)
        XCTAssertEqual(at50.horizontalEdgeInset, 3)
        XCTAssertEqual(at50.verticalEdgeInset, 2)
        XCTAssertEqual(at50.highlightBorderWidth, 2)
        XCTAssertEqual(at50.iconSize, 16)
        XCTAssertEqual(at50.fontHeight, 12)

        // 58 items reaches the end of Stage 1 while still preserving 16pt icon / 12pt font.
        let at58 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 58, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(at58.interCellPadding, 0)
        XCTAssertEqual(at58.horizontalEdgeInset, 3)
        XCTAssertEqual(at58.verticalEdgeInset, 1)
        XCTAssertEqual(at58.highlightBorderWidth, 1)
        XCTAssertEqual(at58.iconSize, 16)
        XCTAssertEqual(at58.fontHeight, 12)
    }

    func testMoreAndMostStage2FloorsOnOverflowAndHoldPastCapacity() {
        // 65 items pushes past Stage 1 (58 max) into Stage 2 for .more (14pt/11pt fits 66).
        let more65 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 65, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(more65.iconSize, 14)
        XCTAssertEqual(more65.fontHeight, 11)
        XCTAssertEqual(more65.highlightBorderWidth, 1)

        // Past .more capacity (100 items), .more holds its 14pt/11pt floor so the list scrolls.
        let more100 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 100, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(more100, more65)

        // 70 items enters .most's deeper Stage 2 floor (12pt icon / 10pt font, tileHeight = 15pt -> 70 items).
        let most70 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 70, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(most70.iconSize, 12)
        XCTAssertEqual(most70.fontHeight, 10)
        XCTAssertEqual(most70.tileHeight, 15)

        // Past .most capacity (120 items), .most holds its 12pt/10pt floor.
        let most120 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 120, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(most120, most70)
    }

    func testCompact13And14InchDisplaysProgressThroughStage1AndStage2() {
        // 14" MBP (982pt - 38pt notch = 944pt usable): base fits 38, Stage 1 fits up to 51, Stage 2 .most fits 61.
        let mbp14Stage1 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 50, usableScreenHeight: 944, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(mbp14Stage1.iconSize, 16)
        XCTAssertEqual(mbp14Stage1.fontHeight, 12)
        XCTAssertEqual(mbp14Stage1.verticalEdgeInset, 1)

        let mbp14Stage2 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 60, usableScreenHeight: 944, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(mbp14Stage2.iconSize, 12)
        XCTAssertEqual(mbp14Stage2.fontHeight, 10)

        // 13" Air (900pt - 38pt notch = 862pt usable): 50 items uses Stage 2 in .more.
        let air13More50 = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 50, usableScreenHeight: 862, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(air13More50.iconSize, 14)
        XCTAssertEqual(air13More50.fontHeight, 11)
    }

    func testPinnedMediumAndLargeNeverShrinkTypography() {
        let medium = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .medium, allowTypographyScaling: false,
                visibleItemCount: 100, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(medium.windowPadding, 4)
        XCTAssertEqual(medium.interCellPadding, 0)
        XCTAssertEqual(medium.verticalEdgeInset, 1)
        XCTAssertEqual(medium.highlightBorderWidth, 1)
        XCTAssertEqual(medium.iconSize, 18)
        XCTAssertEqual(medium.fontHeight, 13)

        let large = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .large, allowTypographyScaling: false,
                visibleItemCount: 100, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(large.verticalEdgeInset, 1)
        XCTAssertEqual(large.iconSize, 20)
        XCTAssertEqual(large.fontHeight, 13.5)
    }

    func testSearchReservedHeightReducesCapacityAndTriggersCompressionEarlier() {
        // Without search, 58 items fits in Stage 1 on 1079pt usable height.
        // With 40pt reserved for the search bar, available height drops to 1020pt, requiring Stage 2.
        let withSearch = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .more, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 58, usableScreenHeight: 1079, searchReservedHeight: 40),
            measureLabelHeight: sampleLabelHeight)
        XCTAssertEqual(withSearch.iconSize, 15)
        XCTAssertEqual(withSearch.fontHeight, 11.5)
    }

    func testFractionalLabelHeightRoundsUpForIntegerTileHeight() {
        let metrics = TitlesDensityLayout.resolve(
            TitlesDensityLayout.Input(
                mode: .most, baseSize: .small, allowTypographyScaling: true,
                visibleItemCount: 70, usableScreenHeight: 1079, searchReservedHeight: 0),
            measureLabelHeight: { _ in 12.4 })
        // ceil(12.4) = 13 > iconSize(12); tileHeight = 13 + 1*2 = 15 (exact integer)
        XCTAssertEqual(metrics.tileHeight, 15)
    }

    // MARK: - Settings UI availability across triggers

    func testAnyTriggerUsesTitlesReflectsGlobalShortcutsAndEnabledGesture() {
        XCTAssertTrue(TitlesDensityLayout.anyTriggerUsesTitles(
            globalStyleIsTitles: true, activeShortcutStylesAreTitles: [false, false],
            gestureEnabled: false, gestureStyleIsTitles: false))

        XCTAssertFalse(TitlesDensityLayout.anyTriggerUsesTitles(
            globalStyleIsTitles: false, activeShortcutStylesAreTitles: [false, false],
            gestureEnabled: false, gestureStyleIsTitles: false))

        XCTAssertTrue(TitlesDensityLayout.anyTriggerUsesTitles(
            globalStyleIsTitles: false, activeShortcutStylesAreTitles: [false, true],
            gestureEnabled: false, gestureStyleIsTitles: false))

        XCTAssertTrue(TitlesDensityLayout.anyTriggerUsesTitles(
            globalStyleIsTitles: false, activeShortcutStylesAreTitles: [false],
            gestureEnabled: true, gestureStyleIsTitles: true))

        XCTAssertFalse(TitlesDensityLayout.anyTriggerUsesTitles(
            globalStyleIsTitles: false, activeShortcutStylesAreTitles: [false],
            gestureEnabled: false, gestureStyleIsTitles: true))
    }

    // MARK: - Existential unboxing helper parity

    private protocol BaseMacroStub {}
    private protocol ParseableMacroStub: BaseMacroStub {
        static func fromString(_ string: String) -> Self?
    }
    private enum DensityStub: Equatable, ParseableMacroStub {
        case `default`, more, most
        static func fromString(_ string: String) -> DensityStub? {
            switch TitlesDensityMode.parse(string) {
            case .default: return .default
            case .more: return .more
            case .most: return .most
            case nil: return nil
            }
        }
    }

    private func unboxedParse<T: ParseableMacroStub>(_ witness: T, _ s: String) -> Any? {
        T.fromString(s)
    }

    private func resolveStub<A>(_ keyValue: String, _ cases: [A]) -> A? {
        if let parseable = cases.first as? any ParseableMacroStub,
           let parsed = unboxedParse(parseable, keyValue) as? A {
            return parsed
        }
        return nil
    }

    func testExistentialUnboxingResolvesConcreteTypeWhenPassedAsBaseProtocolArray() {
        let concreteResolved: DensityStub? = resolveStub("more", [DensityStub.default, .more, .most])
        XCTAssertEqual(concreteResolved, .more)

        let existentialArray: [BaseMacroStub] = [DensityStub.default, DensityStub.more, DensityStub.most]
        let existentialResolved = resolveStub("most", existentialArray) as? DensityStub
        XCTAssertEqual(existentialResolved, .most)
    }
}
