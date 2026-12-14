import CameraCore
import CryptoKit
import XCTest
@testable import FineMeNot

/// Exercise URLSession's real AsyncBytes path without a network dependency.
private final class CameraFeed: URLProtocol, @unchecked Sendable {
    static let generatedAt = ISO8601DateFormatter().string(from: Date.now)
    static let body: Data = {
        let json = """
        {"schemaVersion":1,"version":"large-update","generatedAt":"\(generatedAt)",
         "coverage":"Test","sources":[],"cameras":[{"id":"one","siteID":"one","label":"Main",
         "kind":"speed","geometry":[{"latitude":35,"longitude":-106}],"sourceIDs":["test"],"evidence":"Test"}]}
        """
        // Whitespace keeps the wire size representative without measuring JSON object creation.
        return Data(json.utf8) + Data(repeating: 32, count: 15_000_000)
    }()
    static let digest = SHA256.hash(data: body).map { String(format: "%02x", $0) }.joined()

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "feed.invalid" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let url = request.url!
        let data: Data
        if url.lastPathComponent == "manifest.json" {
            let digest = url.path.contains("corrupt") ? String(repeating: "0", count: 64) : Self.digest
            data = Data("""
            {"schemaVersion":1,"version":"large-update","generatedAt":"\(Self.generatedAt)",
             "recordCount":1,"file":"update.json","sha256":"\(digest)"}
            """.utf8)
        } else {
            data = Self.body
        }
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Length": String(data.count)])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@MainActor
final class CameraStoreTests: XCTestCase {
    func testLargeUpdateFinishesWithinRequestBudgetAndSurvivesRelaunch() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: suite)
        }
        func makeStore() -> CameraStore {
            let config = URLSessionConfiguration.ephemeral
            config.protocolClasses = [CameraFeed.self]
            return CameraStore(defaults: defaults, baseURL: URL(string: "https://feed.invalid/valid/")!,
                               supportDirectory: root, configuration: config)
        }
        let store = makeStore()
        let start = ContinuousClock.now
        let updated = await store.refresh(force: true)
        XCTAssertTrue(updated, store.updateError ?? "Update failed")
        XCTAssertLessThan(start.duration(to: .now), .seconds(20))
        XCTAssertEqual(store.snapshot?.version, "large-update")
        let reopened = makeStore()
        XCTAssertEqual(reopened.snapshot?.version, "large-update")
        XCTAssertNotNil(reopened.lastCheck)
        let checked = await reopened.refresh(force: true)
        XCTAssertTrue(checked)
    }

    func testBadDigestPreservesOfflineSnapshotAndLastCheck() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: suite)
        }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [CameraFeed.self]
        let store = CameraStore(defaults: defaults, baseURL: URL(string: "https://feed.invalid/corrupt/")!,
                                supportDirectory: root, configuration: config)
        let original = try XCTUnwrap(store.snapshot?.version)
        let updated = await store.refresh(force: true)
        XCTAssertFalse(updated)
        XCTAssertEqual(store.supportStage, "validation")
        XCTAssertEqual(store.snapshot?.version, original)
        XCTAssertNil(store.lastCheck)
    }
}
