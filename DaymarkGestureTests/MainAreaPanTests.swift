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
}
