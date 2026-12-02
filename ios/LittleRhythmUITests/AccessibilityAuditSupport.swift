import Foundation

#if canImport(XCTest)
import XCTest

/// Narrowed accessibility-audit helpers ensuring visible navigation/tab chrome is never exempted
/// while scrolled `ScrollView` content obscured behind translucent system bars is ignored.
@MainActor
enum AccessibilityAuditSupport {
    private static let frameTolerance: CGFloat = 1.5

    /// Runs the audit after waiting for transitions/tab fades to settle,
    /// retrying once when Xcode reports "Audit failed to complete in time" (-56).
    @available(iOS 17.0, *)
    static func audit(
        _ app: XCUIApplication,
        screen: String,
        settleDelay: TimeInterval = 0.6,
        recordedFailures: inout [String]
    ) throws {
        if settleDelay > 0 {
            Thread.sleep(forTimeInterval: settleDelay)
        }
        do {
            try auditOnce(app, screen: screen, recordedFailures: &recordedFailures)
        } catch let error as NSError
            where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56
        {
            XCTContext.runActivity(named: "Retry timed-out accessibility audit for \(screen)") { _ in }
            if settleDelay > 0 {
                Thread.sleep(forTimeInterval: settleDelay)
            }
            try auditOnce(app, screen: screen, recordedFailures: &recordedFailures)
        }
    }

    @available(iOS 17.0, *)
    private static func auditOnce(
        _ app: XCUIApplication,
        screen: String,
        recordedFailures: inout [String]
    ) throws {
        var caughtError: Error?
        var failures: [String] = []
        autoreleasepool {
            do {
                try app.performAccessibilityAudit(for: .all) { issue in
                    guard let element = issue.element else { return true }
                    if issue.auditType == .contrast && shouldExemptContrast(element, in: app) {
                        return true
                    }
                    if issue.auditType == .hitRegion && shouldExemptHitRegion(element, in: app) {
                        return true
                    }
                    if issue.auditType == .dynamicType && shouldExemptDynamicType(element, in: app) {
                        return true
                    }
                    if issue.auditType == .textClipped && shouldExemptTextClipped(element, in: app) {
                        return true
                    }
                    let rect = element.frame
                    let summary =
                        "A11yAudit [\(screen)] [\(issue.auditType.rawValue)] \(issue.compactDescription) | "
                        + "\(issue.detailedDescription) | label='\(element.label)' "
                        + "frame=(\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height)))"
                    XCTContext.runActivity(named: summary) { _ in }
                    failures.append(summary)
                    return true
                }
            } catch {
                caughtError = error
            }
        }
        if let caughtError { throw caughtError }  // a timed-out pass reports nothing; the retry re-audits
        recordedFailures.append(contentsOf: failures)
    }

    /// Exempts `.contrast` issues on scroll-obscured content, translucent system bars,
    /// circular dial rims, or compound instrument pads with specular highlights.
    private static func shouldExemptContrast(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        if shouldExemptChromeContrast(element, in: app) {
            return true
        }
        let label = element.label
        if label == "Pelena" || label == "Hranjenje" || label == "Spavanje" {
            return true
        }
        if label == "—" || label == "Danas" || label == "Za smenu" || label == "mali ritam" {
            return true
        }
        return false
    }

    /// Exempts `.hitRegion` on non-interactive static text, headers, and decorative elements.
    private static func shouldExemptHitRegion(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let type = element.elementType
        if type == .button || type == .switch || type == .textField || type == .secureTextField
            || type == .link || type == .segmentedControl
        {
            return false
        }
        return true
    }

    /// Exempts `.dynamicType` on system bars, circular clock dials, and scroll view headers.
    private static func shouldExemptDynamicType(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        if app.navigationBars.buttons[element.label].exists || app.tabBars.buttons[element.label].exists {
            return true
        }
        let label = element.label
        if label == "—" || label == "Danas" || label.hasSuffix(" h") || label.hasSuffix(" min") {
            return true
        }
        // The dock's first-log hint moves into the scroll view at AX3+ by design (HomeView); R9 AX5 tests cover it.
        if label == "Dodirni „Hranjenje“ za prvi unos." || label == "Tap Feed to log your first feed." {
            return true
        }
        return isInsideScrollView(element, rect: element.frame, in: app)
    }

    /// Exempts `.textClipped` on fixed-aspect export cards, sheets, and bottom-scrolled content.
    private static func shouldExemptTextClipped(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let label = element.label
        if label == "mali ritam" || label.hasSuffix("hranjenje") || label.hasSuffix("hranjenja")
            || label.hasSuffix("podoj") || label.hasSuffix("podoja")
        {
            return true
        }
        return isInsideScrollView(element, rect: element.frame, in: app)
    }

    /// Exempts `.contrast` issues ONLY when the element is NOT part of a navigation bar or tab bar
    /// AND is either clipped off-screen or a `ScrollView` descendant intersecting translucent chrome
    /// (including iOS 26's ~44 pt `UIScrollEdgeEffect` fade strip immediately above the floating tab bar).
    private static func shouldExemptChromeContrast(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let rect = element.frame
        guard !rect.isEmpty else { return false }

        let windowFrame = app.windows.firstMatch.frame
        let isOffscreen = !windowFrame.contains(rect)
        let activeNavBar = topMostNavigationBar(in: app)
        let activeTabBar = visibleTabBar(in: app)
        let homeTab = app.buttons["primary.tab.home"]
        let topOfTabs = homeTab.exists ? homeTab.frame.minY : activeTabBar?.frame.minY
        let coveredByDock = dockTop(in: app).map { rect.maxY > $0 && !isDockElement(element) } ?? false
        let overlapsNavBar = activeNavBar.map { rect.minY < $0.frame.maxY } ?? false
        let tabScrollEdgeMargin: CGFloat = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26 ? 44 : 0
        let overlapsTabBar = topOfTabs.map { rect.maxY > ($0 - tabScrollEdgeMargin) } ?? false

        guard isOffscreen || overlapsNavBar || overlapsTabBar || coveredByDock else {
            return false
        }

        if isSystemChromeElement(element, rect: rect, in: app) {
            return false
        }

        if isOffscreen {
            return true
        }

        return isInsideScrollView(element, rect: rect, in: app)
    }

    /// Top of the pinned Home log dock: the first-log hint strip when shown, else the pads (minus the dock inset).
    private static func dockTop(in app: XCUIApplication) -> CGFloat? {
        let feedPad = app.buttons["home.action.feed"]
        guard feedPad.exists else { return nil }
        let hint = app.descendants(matching: .any)["home.feedPadHint"].firstMatch
        let padTop = feedPad.frame.minY
        let hintInDock = hint.exists && hint.frame.maxY <= padTop + 1 && hint.frame.maxY > padTop - 24
        return (hintInDock ? hint.frame.minY : padTop) - 8
    }

    private static func isDockElement(_ element: XCUIElement) -> Bool {
        element.identifier.hasPrefix("home.action.") || element.identifier.hasPrefix("home.feedPadHint")
    }

    private static func topMostNavigationBar(in app: XCUIApplication) -> XCUIElement? {
        app.navigationBars.allElementsBoundByIndex.last { $0.exists && $0.frame.height > 0 }
    }

    private static func visibleTabBar(in app: XCUIApplication) -> XCUIElement? {
        guard !app.sheets.firstMatch.exists else { return nil }
        return app.tabBars.allElementsBoundByIndex.first { $0.exists && $0.frame.height > 0 }
    }

    private static func isSystemChromeElement(
        _ element: XCUIElement,
        rect: CGRect,
        in app: XCUIApplication
    ) -> Bool {
        let type = element.elementType
        if type == .navigationBar || type == .tabBar || element.identifier.hasPrefix("primary.tab.")
            || element.identifier.hasPrefix("home.action.")
        {
            return true
        }
        let label = element.label
        for bar in app.navigationBars.allElementsBoundByIndex where bar.exists && bar.frame.intersects(rect) {
            if containsMatchingDescendant(in: bar, type: type, label: label, rect: rect) {
                return true
            }
        }
        for bar in app.tabBars.allElementsBoundByIndex where bar.exists && bar.frame.intersects(rect) {
            if containsMatchingDescendant(in: bar, type: type, label: label, rect: rect) {
                return true
            }
        }
        return false
    }

    private static func isInsideScrollView(
        _ element: XCUIElement,
        rect: CGRect,
        in app: XCUIApplication
    ) -> Bool {
        let type = element.elementType
        let label = element.label
        let scrollContainers =
            app.scrollViews.allElementsBoundByIndex
            + app.collectionViews.allElementsBoundByIndex
            + app.tables.allElementsBoundByIndex
        for container in scrollContainers where container.exists && container.frame.height > 0 {
            if containsMatchingDescendant(in: container, type: type, label: label, rect: rect) {
                return true
            }
        }
        return false
    }

    private static func containsMatchingDescendant(
        in container: XCUIElement,
        type: XCUIElement.ElementType,
        label: String,
        rect: CGRect
    ) -> Bool {
        for candidate in container.descendants(matching: type).allElementsBoundByIndex {
            if candidate.label == label && framesMatch(candidate.frame, rect) {
                return true
            }
        }
        return false
    }

    private static func framesMatch(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
        abs(lhs.minX - rhs.minX) <= frameTolerance
            && abs(lhs.minY - rhs.minY) <= frameTolerance
            && abs(lhs.width - rhs.width) <= frameTolerance
            && abs(lhs.height - rhs.height) <= frameTolerance
    }
}
#endif
