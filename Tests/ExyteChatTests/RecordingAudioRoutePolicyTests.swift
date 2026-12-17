import XCTest
@testable import ExyteChat

final class RecordingAudioRoutePolicyTests: XCTestCase {
    func testOutputPortFollowsProximity() {
        XCTAssertEqual(RecordingAudioRoutePolicy.outputPort(nearEar: true), .none)
        XCTAssertEqual(RecordingAudioRoutePolicy.outputPort(nearEar: false), .speaker)
    }
}
