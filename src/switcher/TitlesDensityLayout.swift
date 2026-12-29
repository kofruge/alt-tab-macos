import Foundation
import CoreGraphics

/// Density tier controlling how aggressively the single-column `Titles` switcher compresses
/// vertically when open windows exceed the usable screen height.
///
/// - What: Defines the three user-selectable tiers (`default`, `more`, `most`) and string parsing for
///   both numeric indices (`"0"`, `"1"`, `"2"`) and CLI-friendly names (`"default"`, `"more"`, `"most"`).
/// - Why: Keeps density policy pure and testable in both the main app target and the isolated
///   `unit-tests` target without pulling in AppKit or `Preferences`.
enum TitlesDensityMode: Equatable {
    case `default`
    case more
    case most

    /// Parses a persisted or `defaults write` string into a density mode.
    ///
    /// - Parameter rawValue: String representation from UserDefaults (e.g. `"0"`, `"more"`, `"Most"`).
    /// - Returns: Matching `TitlesDensityMode`, or `nil` when unrecognized.
    static func parse(_ rawValue: String) -> TitlesDensityMode? {
        switch rawValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "0", "default": return .default
        case "1", "more": return .more
        case "2", "most": return .most
        default: return nil
        }
    }
}

/// Uncompressed icon and font sizes corresponding to `.small`, `.medium`, and `.large` in Titles mode.
enum TitlesBaseSize: Equatable {
    case small
    case medium
    case large

    var baseIconSize: CGFloat {
        switch self {
        case .small: return 16
        case .medium: return 18
        case .large: return 20
        }
    }

    var baseFontHeight: CGFloat {
        switch self {
        case .small: return 12
        case .medium: return 13
        case .large: return 13.5
        }
    }
}

/// Pure geometric and progressive-density layout calculator for the `Titles` (mini-mode) switcher.
///
/// - What: Computes notch/menu-bar-safe screen bounds, Settings availability across triggers, and
///   progressive Stage 1 (chrome/vertical padding) -> Stage 2 (typography floor) density metrics.
/// - Why: Lets the switcher keep normal breathing room on short lists and tall displays while fitting
///   50+ rows without scrolling when `More` or `Most` is enabled, and pins every boundary in unit tests.
enum TitlesDensityLayout {
    static let defaultMaxHeightOnScreen = CGFloat(0.96)
    static let defaultWindowPadding = CGFloat(8)
    static let defaultInterCellPadding = CGFloat(1)
    static let defaultHorizontalEdgeInset = CGFloat(3)
    static let defaultVerticalEdgeInset = CGFloat(3)
    static let defaultHighlightBorderWidth = CGFloat(2)
    static let minimumMenuBarHeight = CGFloat(24)

    struct Input: Equatable {
        var mode: TitlesDensityMode
        var baseSize: TitlesBaseSize
        var allowTypographyScaling: Bool
        var visibleItemCount: Int
        var usableScreenHeight: CGFloat
        var searchReservedHeight: CGFloat
    }

    struct Metrics: Equatable {
        var maxHeightOnScreen: CGFloat
        var windowPadding: CGFloat
        var interCellPadding: CGFloat
        var horizontalEdgeInset: CGFloat
        var verticalEdgeInset: CGFloat
        var highlightBorderWidth: CGFloat
        var iconSize: CGFloat
        var fontHeight: CGFloat
        var labelHeight: CGFloat

        /// Row height rounded up on the label height so `TileGridLayout.compute`'s `.rounded(.down)`
        /// row stepping never collapses rows into subpixel overlap when `interCellPadding == 0`.
        var tileHeight: CGFloat {
            max(iconSize, ceil(labelHeight)) + verticalEdgeInset * 2
        }
    }

    private struct CandidateStep {
        let maxHeightOnScreen: CGFloat
        let windowPadding: CGFloat
        let interCellPadding: CGFloat
        let verticalEdgeInset: CGFloat
        let highlightBorderWidth: CGFloat
        let iconSize: CGFloat?
        let fontHeight: CGFloat?
        let requiredMode: TitlesDensityMode?
    }

    private static let stage1Steps: [CandidateStep] = [
        CandidateStep(maxHeightOnScreen: 0.97, windowPadding: 8, interCellPadding: 1, verticalEdgeInset: 3, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.98, windowPadding: 8, interCellPadding: 1, verticalEdgeInset: 3, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 8, interCellPadding: 1, verticalEdgeInset: 3, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 6, interCellPadding: 1, verticalEdgeInset: 3, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 1, verticalEdgeInset: 3, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 1, verticalEdgeInset: 2, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 2, highlightBorderWidth: 2, iconSize: nil, fontHeight: nil, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 1, highlightBorderWidth: 1, iconSize: nil, fontHeight: nil, requiredMode: nil),
    ]

    private static let stage2Steps: [CandidateStep] = [
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 1, highlightBorderWidth: 1, iconSize: 15, fontHeight: 11.5, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 1, highlightBorderWidth: 1, iconSize: 14, fontHeight: 11.0, requiredMode: nil),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 1, highlightBorderWidth: 1, iconSize: 13, fontHeight: 10.5, requiredMode: .most),
        CandidateStep(maxHeightOnScreen: 0.99, windowPadding: 4, interCellPadding: 0, verticalEdgeInset: 1, highlightBorderWidth: 1, iconSize: 12, fontHeight: 10.0, requiredMode: .most),
    ]

    /// Computes a screen frame bounded away from both the macOS menu bar and any camera notch while
    /// preserving the Dock insets on `visibleFrame`.
    ///
    /// - What: Clamps the top edge to `min(visibleFrame.maxY, frame.maxY - max(safeAreaTopInset, menuBarHeight))`
    ///   without altering horizontal or bottom Dock reservations.
    /// - Why: `NSScreen.visibleFrame` stops subtracting the menu bar when "Automatically hide and show
    ///   the menu bar" is enabled, which would allow a 99%-height panel to slide behind the notch or
    ///   under an auto-hidden menu bar. Taking `min` avoids double-subtracting when the bar is visible.
    static func safeUsableFrame(frame: CGRect, visibleFrame: CGRect, safeAreaTopInset: CGFloat, menuBarHeight: CGFloat) -> CGRect {
        let reservedTop = max(0, max(safeAreaTopInset, menuBarHeight))
        let safeTop = min(visibleFrame.maxY, frame.maxY - reservedTop)
        let height = max(0, safeTop - visibleFrame.minY)
        return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: visibleFrame.width, height: height)
    }

    /// Returns whether the global style or any active trigger uses the `.titles` style.
    static func anyTriggerUsesTitles(globalStyleIsTitles: Bool, activeShortcutStylesAreTitles: [Bool], gestureEnabled: Bool, gestureStyleIsTitles: Bool) -> Bool {
        globalStyleIsTitles || activeShortcutStylesAreTitles.contains(true) || (gestureEnabled && gestureStyleIsTitles)
    }

    /// Maximum scrollable tile-area height matching `TilesPanel.maxThumbnailsHeight` minus search bar chrome.
    static func availableThumbnailsHeight(usableScreenHeight: CGFloat, maxHeightOnScreen: CGFloat, windowPadding: CGFloat, searchReservedHeight: CGFloat) -> CGFloat {
        let panelMax = (usableScreenHeight * maxHeightOnScreen - windowPadding * 2).rounded()
        return max(0, panelMax - searchReservedHeight)
    }

    /// Total single-column document height matching `TileGridLayout.compute`.
    static func totalDocumentHeight(itemCount: Int, tileHeight: CGFloat, interCellPadding: CGFloat) -> CGFloat {
        guard itemCount > 0 else { return interCellPadding * 2 + tileHeight }
        return interCellPadding + CGFloat(itemCount) * (tileHeight + interCellPadding)
    }

    /// Resolves the least-compressed metrics for the current item count and screen height, stopping as soon
    /// as all visible items fit or holding the tier's floor if they still overflow into scrolling.
    ///
    /// - Parameters:
    ///   - input: Current density mode, resolved base size, item count, and usable vertical space.
    ///   - measureLabelHeight: Font-size probe returning the single-line label height for a font size.
    /// - Returns: The chosen `Metrics` to apply to `Appearance`.
    static func resolve(_ input: Input, measureLabelHeight: (CGFloat) -> CGFloat) -> Metrics {
        var labelHeightCache = [CGFloat: CGFloat]()
        func cachedLabelHeight(_ fontHeight: CGFloat) -> CGFloat {
            if let cached = labelHeightCache[fontHeight] { return cached }
            let measured = measureLabelHeight(fontHeight)
            labelHeightCache[fontHeight] = measured
            return measured
        }
        let baseFontHeight = input.baseSize.baseFontHeight
        let base = Metrics(
            maxHeightOnScreen: defaultMaxHeightOnScreen,
            windowPadding: defaultWindowPadding,
            interCellPadding: defaultInterCellPadding,
            horizontalEdgeInset: defaultHorizontalEdgeInset,
            verticalEdgeInset: defaultVerticalEdgeInset,
            highlightBorderWidth: defaultHighlightBorderWidth,
            iconSize: input.baseSize.baseIconSize,
            fontHeight: baseFontHeight,
            labelHeight: cachedLabelHeight(baseFontHeight)
        )
        guard input.mode != .default, input.visibleItemCount > 0, input.usableScreenHeight > 0 else {
            return base
        }
        if fits(base, input) {
            return base
        }
        var candidates = stage1Steps
        if input.allowTypographyScaling {
            candidates += stage2Steps.filter { $0.requiredMode == nil || $0.requiredMode == input.mode }
        }
        var lastMetrics = base
        for step in candidates {
            let fontHeight = step.fontHeight ?? baseFontHeight
            let metrics = Metrics(
                maxHeightOnScreen: step.maxHeightOnScreen,
                windowPadding: step.windowPadding,
                interCellPadding: step.interCellPadding,
                horizontalEdgeInset: defaultHorizontalEdgeInset,
                verticalEdgeInset: step.verticalEdgeInset,
                highlightBorderWidth: step.highlightBorderWidth,
                iconSize: step.iconSize ?? input.baseSize.baseIconSize,
                fontHeight: fontHeight,
                labelHeight: cachedLabelHeight(fontHeight)
            )
            lastMetrics = metrics
            if fits(metrics, input) {
                return metrics
            }
        }
        return lastMetrics
    }

    private static func fits(_ metrics: Metrics, _ input: Input) -> Bool {
        let available = availableThumbnailsHeight(
            usableScreenHeight: input.usableScreenHeight,
            maxHeightOnScreen: metrics.maxHeightOnScreen,
            windowPadding: metrics.windowPadding,
            searchReservedHeight: input.searchReservedHeight
        )
        let needed = totalDocumentHeight(
            itemCount: input.visibleItemCount,
            tileHeight: metrics.tileHeight,
            interCellPadding: metrics.interCellPadding
        )
        return needed <= available
    }
}
