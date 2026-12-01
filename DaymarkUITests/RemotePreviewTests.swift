import XCTest
import UIKit

/// Explicitly enabled only by the temporary browser-debug workflow.
final class RemotePreviewTests: XCTestCase {
    @MainActor func testRemoteSession() throws {
        let root = URL(fileURLWithPath: "/tmp/daymark-remote-preview")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: root.appendingPathComponent("enabled").path))
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let deadline = Date().addingTimeInterval(1800)
        while Date() < deadline && !FileManager.default.fileExists(atPath: root.appendingPathComponent("stop").path) {
            let commandURL = root.appendingPathComponent("command.json")
            if let data = try? Data(contentsOf: commandURL),
               let c = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                try? FileManager.default.removeItem(at: commandURL)
                let id = c["id"] as? String ?? ""
                let point: (String, String) -> XCUICoordinate = { x, y in
                    app.coordinate(withNormalizedOffset: CGVector(dx: c[x] as? Double ?? 0.5, dy: c[y] as? Double ?? 0.5))
                }
                switch c["type"] as? String {
                case "tap": point("x", "y").tap()
                case "drag": point("x", "y").press(forDuration: 0.05, thenDragTo: point("endX", "endY"), withVelocity: .slow, thenHoldForDuration: 0)
                case "text": app.typeText(c["text"] as? String ?? "")
                case "delete": app.typeText(XCUIKeyboardKey.delete.rawValue)
                case "return": app.typeText(XCUIKeyboardKey.return.rawValue)
                case "restart": app.terminate(); app.launch()
                default: break
                }
                try JSONSerialization.data(withJSONObject: ["id": id]).write(to: root.appendingPathComponent("result.json"), options: .atomic)
            }
            let original = XCUIScreen.main.screenshot().image
            let size = CGSize(width: 402, height: original.size.height / original.size.width * 402)
            let format = UIGraphicsImageRendererFormat(); format.scale = 1
            let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in original.draw(in: CGRect(origin: .zero, size: size)) }
            if let data = image.jpegData(compressionQuality: 0.8) { try data.write(to: root.appendingPathComponent("frame.jpg"), options: .atomic) }
            try Data("ready".utf8).write(to: root.appendingPathComponent("ready"), options: .atomic)
            Thread.sleep(forTimeInterval: 0.25)
        }
    }
}
