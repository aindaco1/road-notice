import Foundation
import Testing
@testable import CameraCore

private let now = Date(timeIntervalSince1970: 1_789_430_400)
private func limit(_ value: Double = 40, unit: String = "mph", conditional: Bool = false,
                   expiry: Date = now.addingTimeInterval(30 * 86400)) -> SpeedLimit {
    SpeedLimit(value: value, unit: unit, sourceID: "agency/test/1", verifiedAt: now.addingTimeInterval(-86400), validUntil: expiry, conditional: conditional)
}
private func camera(_ kind: CameraKind = .speed, limit: SpeedLimit? = limit(), id: String = "test") -> Camera {
    Camera(id: id, label: "Road", kind: kind, geometry: [Coordinate(35.001, -106)], travelBearing: 0, speedLimit: limit)
}
private func fix(speed: Double = 10, uncertainty: Double? = 0.5, age: Double = 0, seconds: Double = 0) -> LocationFix {
    LocationFix(coordinate: Coordinate(35, -106), timestamp: now.addingTimeInterval(seconds-age), accuracy: 5, speed: speed, course: 0, speedAccuracy: uncertainty)
}

@Test func speedPreferenceDefaultsOnForFreshAndUpgradedInstalls() {
    let name = "speed-check-tests-\(UUID())"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    #expect(SpeedCheck.isEnabled(in: defaults))
    defaults.set(true, forKey: "warnings.enabled") // Existing build's saved preference.
    #expect(SpeedCheck.isEnabled(in: defaults))
    defaults.set(false, forKey: SpeedCheck.preferenceKey)
    #expect(!SpeedCheck.isEnabled(in: defaults))
}

@Test func onlySpeedWarningsCanBeQuieted() {
    #expect(SpeedCheck.shouldSuppress(camera(), fix: fix(), now: now))
    #expect(SpeedCheck.shouldSuppress(camera(.possibleSpeed), fix: fix(), now: now))
    for kind in [CameraKind.redLight, .speedAndRedLight] {
        #expect(!SpeedCheck.shouldSuppress(camera(kind), fix: fix(), now: now))
    }
}

@Test func speedUncertaintyAndUnknownsWarnWithoutARecentQuietMatch() {
    let c = camera()
    for f in [fix(speed: -1), fix(speed: .nan), fix(uncertainty: nil), fix(uncertainty: -1),
              fix(uncertainty: 2.1), fix(uncertainty: .infinity), fix(age: 4), fix(age: -1),
              fix(speed: 40 * 0.44704 + 0.01)] {
        #expect(!SpeedCheck.shouldSuppress(c, fix: f, now: now))
    }
    for l in [nil, limit(unit: "knots"), limit(conditional: true), limit(expiry: now),
              limit(0), limit(.nan), limit(expiry: now.addingTimeInterval(91 * 86400))] {
        #expect(!SpeedCheck.shouldSuppress(camera(limit: l), fix: fix(), now: now))
    }
    #expect(SpeedCheck.shouldSuppress(camera(limit: limit(60, unit: "km/h")), fix: fix(), now: now))
}

@Test func oneInterruptionCanRecoverButCannotRenewItself() {
    let index = CameraIndex(cameras: [camera()])
    for (sample, reason) in [(fix(speed: -1, seconds: 1), WarningReason.speedUnavailable),
                             (fix(uncertainty: nil, seconds: 1), .speedUncertain),
                             (fix(uncertainty: 2.01, seconds: 1), .speedUncertain)] {
        var engine = AlertEngine()
        #expect(engine.evaluate(fix(), index: index, now: now).isEmpty)
        #expect(engine.evaluate(sample, index: index, now: now + 1).isEmpty)
        #expect(engine.diagnostic.reason == .waitingForSpeed)
        #expect(engine.encounters.isEmpty)
        var recovered = engine
        #expect(recovered.evaluate(fix(seconds: 2), index: index, now: now + 2).isEmpty)
        #expect(recovered.diagnostic.reason == .belowSpeedLimit)
        let next = fix(speed: sample.speed, uncertainty: sample.speedAccuracy, seconds: 2)
        #expect(engine.evaluate(next, index: index, now: now + 2).map(\.reason) == [reason])
        #expect(engine.evaluate(fix(seconds: 3), index: index, now: now + 3).isEmpty)
        #expect(engine.diagnostic.reason == .cooldown)
    }
}

@Test func recoveryRequiresSameCameraLimitAndRecentSampleAndDelivery() {
    let index = CameraIndex(cameras: [camera()])
    var quiet = AlertEngine()
    #expect(quiet.evaluate(fix(), index: index, now: now).isEmpty)
    let delayed = fix(seconds: 1)
    var short = quiet
    #expect(short.evaluate(delayed, index: index, now: now + 4.01).isEmpty)
    #expect(short.diagnostic.reason == .waitingForSpeed)
    var late = quiet
    #expect(late.evaluate(delayed, index: index, now: now + 5.01).first?.reason == .readingOutOfDate)
    var gap = quiet
    #expect(gap.evaluate(fix(uncertainty: -1, seconds: 2.01), index: index, now: now + 2.01)
        .first?.reason == .speedUncertain)

    let bad = fix(uncertainty: -1, seconds: 1)
    for (updated, reason) in [(camera(limit: limit(35)), WarningReason.speedUncertain),
                              (camera(id: "other"), .speedUncertain), (camera(limit: nil), .limitUnavailable),
                              (camera(.redLight), .redLight), (camera(.speedAndRedLight), .redLight)] {
        var engine = quiet
        #expect(engine.evaluate(bad, index: CameraIndex(cameras: [updated]), now: now + 1).first?.reason == reason)
    }
    #expect(quiet.evaluate(bad, index: index, now: now + 1, quietBelowSpeedLimit: false).first?.reason == .quietOff)
}

@Test func firstAboveLimitReadingAlwaysWarnsEvenDuringRecovery() {
    let index = CameraIndex(cameras: [camera()])
    var quiet = AlertEngine()
    #expect(quiet.evaluate(fix(speed: 40 * 0.44704), index: index, now: now).isEmpty)
    var waiting = quiet
    #expect(waiting.evaluate(fix(uncertainty: nil, seconds: 1), index: index, now: now + 1).isEmpty)
    for start in [quiet, waiting] {
        for accuracy in [0.5, -1, 2.1] {
            var engine = start
            let firstOver = fix(speed: 40.01 * 0.44704, uncertainty: accuracy, seconds: 2)
            #expect(engine.evaluate(firstOver, index: index, now: now + 2).map(\.reason) == [.aboveLimit])
        }
    }
    let delayedOver = fix(speed: 40.01 * 0.44704, seconds: 1)
    #expect(quiet.evaluate(delayedOver, index: index, now: now + 4.01).first?.reason == .aboveLimit)
}

@Test func missingSpeedCannotDeferWarningWhenDisplacementAlreadyExceedsLimit() {
    var engine = AlertEngine()
    let index = CameraIndex(cameras: [camera()])
    #expect(engine.evaluate(fix(), index: index, now: now).isEmpty)
    let moved = LocationFix(coordinate: Coordinate(35.0004, -106), timestamp: now + 2,
                            accuracy: 5, speed: -1, course: 0)
    #expect(engine.evaluate(moved, index: index, now: now + 2).first?.reason == .speedUnavailable)
    #expect((engine.diagnostic.speed ?? 0) > 40 * 0.44704)
}

@Test func quietApproachStaysArmedAndCanWarnOnAccelerationOrToggleOff() {
    let index = CameraIndex(cameras: [camera()]); var engine = AlertEngine()
    #expect(engine.evaluate(fix(), index: index, now: now).isEmpty)
    #expect(engine.diagnostic.reason == .belowSpeedLimit)
    #expect(engine.encounters.isEmpty)
    #expect(engine.evaluate(fix(speed: 20, seconds: 1), index: index, now: now.addingTimeInterval(1)).count == 1)
    #expect(engine.evaluate(fix(speed: 20, seconds: 2), index: index, now: now.addingTimeInterval(2)).isEmpty)
    var off = AlertEngine()
    #expect(off.evaluate(fix(), index: index, now: now, quietBelowSpeedLimit: false).count == 1)
}

@Test func publishedEnrichmentDecodesInCurrentAppAndKeepsRedLightWarnings() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let snapshot = try CameraSnapshot.decode(Data(contentsOf: root.appending(path: "Data/Published/cameras.json")))
    try snapshot.validate(now: snapshot.generatedAt)
    for camera in snapshot.cameras {
        if let limit = camera.speedLimit {
            #expect(camera.kind == .speed || camera.kind == .possibleSpeed)
            #expect(limit.metersPerSecond(at: snapshot.generatedAt) != nil)
        }
    }
}

@Test func verifiedCoorsApproachesQuietAtOrBelow45AndWarnAboveOrWithUnknownSpeedAccuracy() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let snapshot = try CameraSnapshot.decode(Data(contentsOf: root.appending(path: "Data/Published/cameras-2026-09-28-161eb14e875c-1f615099.json")))
    let cameras = snapshot.cameras.filter { $0.id.hasPrefix("abq-coors-st-joseph-") }
    #expect(cameras.count == 2)
    for camera in cameras {
        #expect(camera.kind == .speed)
        #expect(camera.speedLimit?.value == 45)
        func observed(_ mph: Double, uncertainty: Double? = 0.5) -> LocationFix {
            LocationFix(coordinate: camera.geometry[0], timestamp: snapshot.generatedAt,
                accuracy: 5, speed: mph * 0.44704, course: camera.travelBearing, speedAccuracy: uncertainty)
        }
        #expect(SpeedCheck.shouldSuppress(camera, fix: observed(40), now: snapshot.generatedAt))
        #expect(SpeedCheck.shouldSuppress(camera, fix: observed(44), now: snapshot.generatedAt))
        #expect(SpeedCheck.shouldSuppress(camera, fix: observed(45), now: snapshot.generatedAt))
        #expect(!SpeedCheck.shouldSuppress(camera, fix: observed(45.01), now: snapshot.generatedAt))
        #expect(!SpeedCheck.shouldSuppress(camera, fix: observed(40, uncertainty: nil), now: snapshot.generatedAt))
    }
}

@Test func onlyReviewedFieldLimitsSurviveTheirReviewDate() throws {
    let observed = now.addingTimeInterval(-730 * 86400)
    func old(_ basis: String?, source: String = "field/test/nb", conditional: Bool = false) -> SpeedLimit {
        SpeedLimit(value: 45, unit: "mph", sourceID: source, verifiedAt: observed,
                   validUntil: observed.addingTimeInterval(30 * 86400), conditional: conditional, basis: basis)
    }
    let field = old("field-verified")
    #expect(field.metersPerSecond(at: field.validUntil) == 45 * 0.44704)
    #expect(field.metersPerSecond(at: now) == 45 * 0.44704)
    #expect(field.metersPerSecond(at: observed.addingTimeInterval(-1)) == nil)
    for stale in [old(nil), old("agency-posted"), old("road-matched"), old("osm-posted"),
                  old("conservative-lower-bound"), old("field-verified", source: "agency/test"),
                  old("field-verified", conditional: true)] {
        #expect(stale.metersPerSecond(at: now) == nil)
    }
    let roundTrip = try JSONDecoder().decode(SpeedLimit.self, from: JSONEncoder().encode(field))
    #expect(roundTrip == field)
}

@Test func legacyObservationCannotOverrideReplacementOrExpiredBound() throws {
    let observation: [String: Any] = [
        "value": 45, "unit": "mph", "sourceID": "field/test/nb", "sourceURL": "https://example.org/field",
        "evidence": "Approach sign", "verifiedAt": "2024-01-01T00:00:00Z"
    ]
    func decode(_ raw: [String: Any]?, selected: SpeedLimit? = nil) throws -> Camera {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        var record = try #require(JSONSerialization.jsonObject(with: encoder.encode(camera(limit: selected))) as? [String: Any])
        record["speedLimitObservation"] = raw
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Camera.self, from: JSONSerialization.data(withJSONObject: record))
    }
    let legacy = try decode(observation)
    #expect(legacy.speedLimit?.isFieldVerified == true)
    #expect(SpeedCheck.shouldSuppress(legacy, fix: fix(speed: 45 * 0.44704), now: now))
    #expect(!SpeedCheck.shouldSuppress(legacy, fix: fix(speed: 45.01 * 0.44704), now: now))
    #expect(!SpeedCheck.shouldSuppress(legacy, fix: fix(uncertainty: nil), now: now))
    for change: [String: Any] in [["conditional": true], ["sourceID": "osm/node/1"], ["evidence": ""],
                                 ["sourceURL": ""], ["unit": "knots"], ["verifiedAt": "2099-01-01T00:00:00Z"]] {
        let invalid = try decode(observation.merging(change) { _, new in new })
        #expect(!SpeedCheck.shouldSuppress(invalid, fix: fix(), now: now))
    }
    let withdrawn = try decode(nil)
    #expect(withdrawn.speedLimit == nil)
    let changed = try decode(observation, selected: limit(35))
    #expect(!SpeedCheck.shouldSuppress(changed, fix: fix(speed: 40 * 0.44704), now: now))
    let expired = try decode(observation, selected: limit(35, expiry: now))
    #expect(!SpeedCheck.shouldSuppress(expired, fix: fix(), now: now))
}
