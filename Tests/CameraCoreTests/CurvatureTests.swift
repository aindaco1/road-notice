import Foundation
import Testing
@testable import CameraCore

private struct Selection: Decodable {
    struct Case: Decodable { let id, way: String }
    let snapshot: String
    let cases: [Case]
}

@Test func curvatureSelectedApproachesAndAdjacentRoads() throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let selection = try JSONDecoder().decode(Selection.self, from: Data(contentsOf: root.appending(path: "Tests/Fixtures/curvature.json")))
    let snapshot = try CameraSnapshot.decode(Data(contentsOf: root.appending(path: "Data/Published/" + selection.snapshot)))
    #expect(Set(selection.cases.map(\.id)).count == 10)
    for item in selection.cases {
        let camera = try #require(snapshot.cameras.first { $0.id == item.id })
        let zone = try #require(camera.roadZone)
        #expect(zone.sourceIDs.contains(item.way))
        var alternatives = 0
        for accuracy in [5.0, 12.0] {
            func warns(_ p: Coordinate, _ course: Double) -> Bool {
                let fix = LocationFix(coordinate: p, timestamp: snapshot.generatedAt, accuracy: accuracy,
                                      speed: 25, course: course, speedAccuracy: 0.5)
                return zone.assess(fix, course: course, history: [], lead: 375).reason == .warning
            }
            var alerted = false
            for (a, b) in zip(zone.geometry, zone.geometry.dropFirst()) {
                let heading = Geometry.bearing(from: a, to: b)
                let n = max(1, Int(ceil(Geometry.distance(a, b) / 20)))
                for step in 0..<n {
                    let t = (Double(step) + 0.5) / Double(n)
                    let p = Coordinate(a.latitude + (b.latitude - a.latitude) * t, a.longitude + (b.longitude - a.longitude) * t)
                    alerted = alerted || warns(p, heading)
                    #expect(!warns(p, (heading + 180).truncatingRemainder(dividingBy: 360)), "Reverse on \(item.id)")
                }
            }
            #expect(alerted, "Missed \(item.id) at \(accuracy) m")
            for road in zone.alternatives {
                for (a, b) in zip(road.geometry, road.geometry.dropFirst()) {
                    let p = Coordinate((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2)
                    let position = Geometry.project(p, onto: zone.geometry)
                    guard position.distance <= zone.halfWidthMeters + 10 else { continue }
                    alternatives += 1
                    #expect(!warns(p, Geometry.bearing(from: a, to: b)), "Adjacent road on \(item.id)")
                }
            }
        }
        #expect(alternatives > 0, "No nearby alternative replayed for \(item.id)")
    }
}
