import XCTest
import UIKit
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

}
