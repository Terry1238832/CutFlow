import XCTest
@testable import CutFlowCore
@testable import CutFlow

final class AccessGuideTests: XCTestCase {
    private func pane(_ major: Int, _ minor: Int, _ patch: Int = 0) -> AccessPane {
        AccessPane(version: OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: patch))
    }

    func testPaneNameFollowsTheMacOSVersion() {
        XCTAssertEqual(pane(13, 0), .accessibility)
        XCTAssertEqual(pane(26, 9), .accessibility)
        XCTAssertEqual(pane(27, 0), .deviceControl)
        XCTAssertEqual(pane(27, 2, 1), .deviceControl)
        XCTAssertEqual(pane(27, 3), .protectionOverride)
        XCTAssertEqual(pane(27, 4), .protectionOverride)
        XCTAssertEqual(pane(28, 0), .protectionOverride)
    }

    func testScopeWithoutTheNewCheckFollowsTheOldEvidence() {
        XCTAssertEqual(AccessScope(hasAccess: true, reportedTrust: true, trustedForAllApps: nil), .allApps)
        XCTAssertEqual(AccessScope(hasAccess: true, reportedTrust: false, trustedForAllApps: nil), .allApps)
        XCTAssertEqual(AccessScope(hasAccess: false, reportedTrust: true, trustedForAllApps: nil), .none)
    }

    func testChosenAppsIsNotFullAccess() {
        XCTAssertEqual(AccessScope(hasAccess: true, reportedTrust: true, trustedForAllApps: false), .chosenApps)
        // Finder isn't among the chosen apps, so the real call is refused while the flag says yes.
        XCTAssertEqual(AccessScope(hasAccess: false, reportedTrust: true, trustedForAllApps: false), .chosenApps)
        XCTAssertEqual(AccessScope(hasAccess: true, reportedTrust: false, trustedForAllApps: false), .chosenApps)
    }

    func testNoGrantAndFullGrantOnNewSystems() {
        XCTAssertEqual(AccessScope(hasAccess: false, reportedTrust: false, trustedForAllApps: false), .none)
        XCTAssertEqual(AccessScope(hasAccess: true, reportedTrust: true, trustedForAllApps: true), .allApps)
        // A stale record: the flag is on but the real call is refused.
        XCTAssertEqual(AccessScope(hasAccess: false, reportedTrust: true, trustedForAllApps: true), .none)
    }

    func testGuideNamesThePaneAndTheRightChoice() {
        for pane in [AccessPane.accessibility, .deviceControl, .protectionOverride] {
            let text = AccessGuide(pane: pane, scope: .none).steps.joined()
            XCTAssertTrue(text.contains(pane.name) && text.contains(pane.englishName))
            XCTAssertEqual(text.contains("覆盖系统保护"), pane == .protectionOverride)
        }
    }

    func testNewGuideRemovesAnOldEntryBeforeAdding() {
        for scope in [AccessScope.none, .chosenApps] {
            let steps = AccessGuide(pane: .protectionOverride, scope: scope).steps
            XCTAssertTrue(steps[1].contains("− 移除"))
            XCTAssertTrue(steps[2].contains("+"))
        }
    }

    func testAllAppsQuestionIsAskedOnlyWhereMacOSHasIt() {
        XCTAssertEqual(AccessibilityCheck.trustedForAllApps() != nil, AccessPane.current == .protectionOverride)
    }
}
