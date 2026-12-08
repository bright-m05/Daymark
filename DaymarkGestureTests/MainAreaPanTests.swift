import XCTest
import UIKit
import SwiftUI
@testable import Daymark

@MainActor
final class MainAreaPanTests: XCTestCase {
    func testHorizontalNavigationDoesNotShareRecognitionWithScrolling() {
        let coordinator = MainAreaPan(changed: { _ in }, ended: { _, _, _ in }).makeCoordinator()
        let scroll = UIScrollView()
        XCTAssertFalse(coordinator.gestureRecognizer(coordinator.pan,
            shouldRecognizeSimultaneouslyWith: scroll.panGestureRecognizer))
    }
    func testScrollPanWaitsForNavigationDirectionDecision() {
        let coordinator = MainAreaPan(changed: { _ in }, ended: { _, _, _ in }).makeCoordinator()
        let delegate: UIGestureRecognizerDelegate = coordinator
        let scroll = UIScrollView()
        XCTAssertTrue(delegate.gestureRecognizer?(coordinator.pan,
            shouldBeRequiredToFailBy: scroll.panGestureRecognizer) ?? false)
        let tap = UITapGestureRecognizer()
        scroll.addGestureRecognizer(tap)
        XCTAssertFalse(delegate.gestureRecognizer?(coordinator.pan,
            shouldBeRequiredToFailBy: tap) ?? false)
    }

    func testReturnCommitsOneLevelWithoutAnotherAnimation() {
        var routes = [1, 2]
        var writes = 0
        let path = Binding<[Int]>(get: { routes }, set: { value, transaction in
            XCTAssertTrue(transaction.disablesAnimations)
            XCTAssertNil(transaction.animation)
            writes += 1; routes = value
        })
        let action = NavigationReturnAction(path: path)
        XCTAssertTrue(action.perform())
        XCTAssertEqual(routes, [1])
        XCTAssertFalse(action.perform())
        XCTAssertEqual(routes, [1])
        XCTAssertEqual(writes, 1)
    }
    func testLateReturnCannotRemoveAReplacementDestination() {
        var routes = [1, 2]
        let path = Binding(get: { routes }, set: { routes = $0 })
        let action = NavigationReturnAction(path: path)
        routes = [1, 3]
        XCTAssertFalse(action.perform())
        XCTAssertEqual(routes, [1, 3])
    }
    func testEmptyNavigationReturnDoesNothing() {
        var writes = 0
        let path = Binding<[Int]>(get: { [] }, set: { _ in writes += 1 })
        XCTAssertFalse(NavigationReturnAction(path: path).perform())
        XCTAssertEqual(writes, 0)
    }

    func testSheetReturnClearsOnlyItsOwnPresentationWithoutAnimation() {
        struct Item: Identifiable { let id: Int }
        var current: Item? = nil
        var writes = 0
        let item = Binding<Item?>(get: { current }, set: { value, transaction in
            XCTAssertTrue(transaction.disablesAnimations)
            XCTAssertNil(transaction.animation)
            writes += 1; current = value
        })
        let action = NavigationReturnAction(item: item, expectedID: 1)
        current = Item(id: 1)
        XCTAssertTrue(action.perform())
        XCTAssertNil(current)
        XCTAssertFalse(action.perform())
        XCTAssertEqual(writes, 1)
        current = Item(id: 2)
        XCTAssertFalse(action.perform())
        XCTAssertEqual(current?.id, 2)
    }

}
