import XCTest
import ScreenSaver
@testable import MatrixDigitalRain

final class MatrixDigitalRainViewTests: XCTestCase {

    private var originalNotificationCenter: NotificationCenter!
    private var originalTerminate: (() -> Void)!
    private var testNotificationCenter: NotificationCenter!
    private var terminateCount = 0

    /// Routes stop notifications through a private center and replaces process
    /// termination, so no test ever listens to real screensaver notifications
    /// or exits the test runner.
    override func setUp() {
        super.setUp()
        originalNotificationCenter = MatrixDigitalRainView.lifecycleNotificationCenter
        originalTerminate = MatrixDigitalRainView.terminateHostProcess
        testNotificationCenter = NotificationCenter()
        terminateCount = 0
        MatrixDigitalRainView.lifecycleNotificationCenter = testNotificationCenter
        MatrixDigitalRainView.terminateHostProcess = { [unowned self] in self.terminateCount += 1 }
    }

    override func tearDown() {
        MatrixDigitalRainView.lifecycleNotificationCenter = originalNotificationCenter
        MatrixDigitalRainView.terminateHostProcess = originalTerminate
        super.tearDown()
    }

    private func makeView(
        width: CGFloat = 1920, height: CGFloat = 1080, isPreview: Bool = true
    ) -> MatrixDigitalRainView? {
        let frame = NSRect(x: 0, y: 0, width: width, height: height)
        return MatrixDigitalRainView(frame: frame, isPreview: isPreview)
    }

    private func postWillStop() {
        testNotificationCenter.post(name: MatrixDigitalRainView.willStopNotification, object: nil)
    }

    // MARK: - Initialization

    func testInitializationSucceeds() {
        let view = makeView()
        XCTAssertNotNil(view)
    }

    func testAnimationTimeInterval() {
        let view = makeView()
        XCTAssertNotNil(view)
        let expected = 1.0 / MatrixConfig.fps
        XCTAssertEqual(view!.animationTimeInterval, expected, accuracy: 0.001)
    }

    func testInitializationWithVariousFrameSizes() {
        XCTAssertNotNil(makeView(width: 100, height: 100))
        XCTAssertNotNil(makeView(width: 3840, height: 2160))
        XCTAssertNotNil(makeView(width: 1920, height: 1080))
    }

    // MARK: - Properties

    func testHasConfigureSheetReturnsFalse() {
        let view = makeView()
        XCTAssertNotNil(view)
        XCTAssertFalse(view!.hasConfigureSheet)
    }

    func testConfigureSheetReturnsNil() {
        let view = makeView()
        XCTAssertNotNil(view)
        XCTAssertNil(view!.configureSheet)
    }

    func testIsPreviewFlag() {
        let view = makeView()
        XCTAssertNotNil(view)
        XCTAssertTrue(view!.isPreview)
    }

    // MARK: - Animation smoke test

    func testAnimateOneFrameDoesNotCrash() {
        guard let view = makeView() else {
            XCTFail("Failed to create view")
            return
        }
        view.startAnimation()
        for _ in 0..<100 {
            view.animateOneFrame()
        }
        view.stopAnimation()
    }

    // MARK: - Host process lifecycle

    func testWillStopNotificationName() {
        XCTAssertEqual(MatrixDigitalRainView.willStopNotification.rawValue, "com.apple.screensaver.willstop")
    }

    func testWillStopTerminatesHostProcessForFullscreenView() {
        let view = makeView(isPreview: false)
        XCTAssertNotNil(view)
        postWillStop()
        XCTAssertEqual(terminateCount, 1)
    }

    func testWillStopDoesNotTerminateForPreviewView() {
        let view = makeView(isPreview: true)
        XCTAssertNotNil(view)
        postWillStop()
        XCTAssertEqual(terminateCount, 0)
    }

    func testOtherScreensaverNotificationsDoNotTerminate() {
        let view = makeView(isPreview: false)
        XCTAssertNotNil(view)
        testNotificationCenter.post(name: Notification.Name("com.apple.screensaver.didstart"), object: nil)
        testNotificationCenter.post(name: Notification.Name("com.apple.screensaver.didstop"), object: nil)
        XCTAssertEqual(terminateCount, 0)
    }

    func testDeallocatedViewStopsObservingWillStop() {
        weak var weakView: MatrixDigitalRainView?
        autoreleasepool {
            let view = makeView(isPreview: false)
            weakView = view
        }
        XCTAssertNil(weakView, "View should deallocate once released")
        postWillStop()
        XCTAssertEqual(terminateCount, 0)
    }
}
