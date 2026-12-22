import AppKit
import XCTest
@testable import CutFlow

final class FinderContextMenuTests: XCTestCase {
    func testOnlyEnabledNativeContextMoveIdentifierMatches() {
        XCTAssertTrue(FinderContextMenu.isMoveItem(identifier: "cmdMoveItemsHere:", enabled: true))
        for id: String? in [nil, "paste:", "cmdPasteExactly:", "cmdMoveToTrash:", "executePlugInCommand:"] {
            XCTAssertFalse(FinderContextMenu.isMoveItem(identifier: id, enabled: true))
        }
        XCTAssertFalse(FinderContextMenu.isMoveItem(identifier: "cmdMoveItemsHere:", enabled: false))
    }

    func testBackgroundMenuNeverCountsAsTheSelectedFolder() {
        // Identifiers read from Finder on macOS 27.2: icon/gallery empty area,
        // then the selected folder's own menu.
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers:
            ["cmdNewFolderAtMouseLocation:", "paste:", "cmdMoveItemsHere:", "cmdPasteExactly:", ""]), .background)
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers:
            ["cmdOpenInNewTab:", "cmdOpenInNewWindow:", "paste:", "cmdMoveItemsHere:", "cmdPasteExactly:", ""]), .folderItem)
    }

    func testNewFolderWithSelectionDoesNotRejectAnItemMenu() {
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers:
            ["cmdOpenInNewTab:", "cmdNewFolderWithSelection:", "cmdMoveItemsHere:"]), .folderItem)
    }

    func testHalfFilledMenuIsNotTrusted() {
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers: []), .unknown)
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers: ["paste:", "cmdMoveItemsHere:"]), .unknown)
        XCTAssertEqual(FinderContextMenu.menuTarget(identifiers: ["cmdOpenInNewTab:", "cmdNewFolderAtMouseLocation:"]), .background)
    }

    func testContextMenuWaitsForPhysicalCommandRelease() {
        XCTAssertFalse(FinderContextMenu.canOpenMenu(physicalFlags: [.maskCommand]))
        XCTAssertFalse(FinderContextMenu.canOpenMenu(physicalFlags: [.maskCommand, .maskControl]))
        XCTAssertTrue(FinderContextMenu.canOpenMenu(physicalFlags: []))
    }

    func testContextKeyIsPairedControlReturnAndTaggedForTapBypass() {
        for down in [true, false] {
            let event = FinderContextMenu.menuKey(down: down)!
            XCTAssertEqual(event.type, down ? .keyDown : .keyUp)
            XCTAssertEqual(event.flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift]), .maskControl)
            XCTAssertEqual(event.getIntegerValueField(.keyboardEventKeycode), 36)
            XCTAssertEqual(event.getIntegerValueField(.eventSourceUserData), FinderContextMenu.eventMarker)
            XCTAssertEqual(NSEvent(cgEvent: event)?.charactersIgnoringModifiers, "\r")
        }
    }

    func testDismissKeyTargetsOnlyTheMenuAndIsTagged() {
        for down in [true, false] {
            let event = FinderContextMenu.dismissKey(down: down)!
            XCTAssertEqual(event.type, down ? .keyDown : .keyUp)
            XCTAssertEqual(event.getIntegerValueField(.keyboardEventKeycode), 53)
            XCTAssertEqual(event.getIntegerValueField(.eventSourceUserData), FinderContextMenu.eventMarker)
        }
    }
}
