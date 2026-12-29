# Titles Density Layout & Notch/Menu-Bar Safe Area — Specs

## Summary

`TitlesDensityLayout` computes progressive density metrics for the single-column `.titles` (mini-mode)
switcher (`Default`, `More`, `Most`) and clamps screen bounds strictly below the macOS menu bar and
camera notch (`safeUsableFrame`).

- **No artificial cap:** Shorter lists keep uncompressed spacing, and tall displays naturally show as
  many items as fit without compressing or capping.
- **Stage 1 first (chrome & vertical padding):** When items overflow, `.more` and `.most` expand
  `maxHeightOnScreen` (`0.96 → 0.99`), shrink outer `windowPadding` (`8 → 4`), drop `interCellPadding`
  (`1 → 0`), tighten `verticalEdgeInset` (`3 → 1`), and thin `highlightBorderWidth` (`2 → 1`) while
  leaving `horizontalEdgeInset` (`3pt`), icon size, and font size untouched.
- **Stage 2 typography floor (`Auto` and `Small` only):** If Stage 1 still overflows and
  `allowTypographyScaling` is `true`, `.more` steps down to `14pt` icon / `11pt` font, and `.most` steps
  down to `12pt` icon / `10pt` font. Pinned `Medium` and `Large` presets run Stage 1 only. Past the
  tier's floor, the floor metrics are held and the switcher scrolls normally.
- **Notch & menu bar safety:** `safeUsableFrame` keeps the top edge at
  `min(visibleFrame.maxY, frame.maxY - max(safeAreaTopInset, menuBarHeight))` so auto-hidden menu bars
  and notched displays never overlap the switcher panel, without double-subtracting visible menu bars.

## Test scenarios

Mirrors `TitlesDensityLayoutTests.swift` 1:1.

- **testParseAcceptsNumericAndNamedValuesCaseInsensitively** — `"0"/"1"/"2"`, `"default"/"more"/"most"`, whitespace/casing variants parse; invalid strings return `nil`.
- **testSafeUsableFrameDoesNotDoubleSubtractVisibleMenuBar** — when `visibleFrame` already excludes the menu bar or notch, the visible top edge and Dock margins are preserved unchanged.
- **testSafeUsableFrameReservesNotchAndMenuBarWhenMenuBarAutoHides** — when `visibleFrame == frame`, reserves `safeAreaTopInset` on notched displays and `menuBarHeight` on non-notched displays while preserving secondary-monitor negative/non-zero origins and clamping tiny frames to `>= 0`.
- **testDefaultModeNeverCompressesEvenOnOverflow** — `.default` stays at base metrics (`0.96`, `8`, `1`, `3`, `16pt`/`12pt`) for 100 items.
- **testInvalidOrEmptyInputsReturnBaseMetrics** — `0`, negative item count, or `0` screen height return uncompressed base metrics safely.
- **testShortListAndTallScreenStayUncompressed** — 20 items on a 16" MBP and 48 items on a 27" 1440p monitor remain uncompressed in `.more` and `.most` without capping.
- **testProgressiveCompressionOn16InchDisplayReaches50And58WithoutFontShrink** — on `1079pt` usable height, 44 items stay uncompressed, 46 items adjust only chrome/padding, 50 items fit in Stage 1 keeping `16pt` icon / `12pt` font / `3pt` horizontal inset, and 58 items reach the Stage 1 floor still keeping `16pt` / `12pt`.
- **testMoreAndMostStage2FloorsOnOverflowAndHoldPastCapacity** — on `1079pt` usable height, 64+ items enter Stage 2 stopping at `14pt`/`11pt` in `.more` and `12pt`/`10pt` in `.most`, holding each floor at 100+ items.
- **testCompact13And14InchDisplaysProgressThroughStage1AndStage2** — verifies progressive Stage 1 and Stage 2 thresholds on 14" (`944pt`) and 13" (`862pt`) usable heights.
- **testPinnedMediumAndLargeNeverShrinkTypography** — with `allowTypographyScaling == false`, 100 items in `.most` stay at `18/13` (Medium) and `20/13.5` (Large) after Stage 1 chrome compression.
- **testSearchReservedHeightReducesCapacityAndTriggersCompressionEarlier** — reserving Search bar height ensures total panel height stays within `usableScreenHeight` and compresses sooner.
- **testFractionalLabelHeightRoundsUpForIntegerTileHeight** — fractional measured heights round up cleanly in `tileHeight` to prevent subpixel overlap when `interCellPadding == 0`.
- **testAnyTriggerUsesTitlesReflectsGlobalShortcutsAndEnabledGesture** — verifies UI enablement across global style, active shortcut overrides, and enabled vs disabled gestures.
- **testExistentialUnboxingResolvesConcreteTypeWhenPassedAsBaseProtocolArray** — verifies the existential unboxing pattern so `[MacroPreference]` arrays still resolve `StringParseableMacroPreference` overrides.
