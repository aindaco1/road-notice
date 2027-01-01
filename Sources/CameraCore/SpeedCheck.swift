import Foundation

/// An approved posted limit or conservative suppression bound for this approach.
/// The publisher may reduce fully known conditional limits to their minimum;
/// unresolved conditions, unknown units and expired automated evidence still warn.
public struct SpeedLimit: Codable, Hashable, Sendable {
    public let value: Double
    public let unit: String
    public let sourceID: String
    public let verifiedAt: Date
    public let validUntil: Date
    public let conditional: Bool
    public let basis: String?

    public init(value: Double, unit: String, sourceID: String, verifiedAt: Date,
                validUntil: Date, conditional: Bool = false, basis: String? = nil) {
        self.value = value; self.unit = unit; self.sourceID = sourceID
        self.verifiedAt = verifiedAt; self.validUntil = validUntil; self.conditional = conditional
        self.basis = basis
    }

    // Schema 1 still carries the old review date for earlier app versions.
    public var isFieldVerified: Bool {
        basis == "field-verified" && sourceID.hasPrefix("field/") && sourceID.count > 6
    }

    public func metersPerSecond(at now: Date) -> Double? {
        guard !conditional, !sourceID.isEmpty, value.isFinite,
              verifiedAt <= now, verifiedAt < validUntil, isFieldVerified || now < validUntil,
              validUntil.timeIntervalSince(verifiedAt) <= 90 * 86400 else { return nil }
        switch unit {
        case "mph" where (5...85).contains(value): return value * 0.44704
        case "km/h" where (8...140).contains(value): return value / 3.6
        default: return nil
        }
    }
}

/// Stored with a notification instead of the speed or location that triggered it.
public enum WarningReason: String, Codable, Sendable {
    case aboveLimit, speedUnavailable, speedUncertain, readingOutOfDate
    case limitUnavailable, quietOff, redLight
}

public enum SpeedCheck {
    enum Decision: Equatable {
        case quiet, waitForSpeed, warn(WarningReason)
    }

    private static let maximumAge: TimeInterval = 3
    private static let recoveryWindow: TimeInterval = 2

    public static let preferenceKey = "warnings.quietBelowSpeedLimit"
    public static func isEnabled(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: preferenceKey) as? Bool ?? true
    }

    public static func shouldSuppress(_ camera: Camera, fix: LocationFix, now: Date) -> Bool {
        evaluate(camera, fix: fix, now: now, enabled: true, previousQuietAt: nil) == .quiet
    }

    static func evaluate(_ camera: Camera, fix: LocationFix, now: Date,
                         enabled: Bool, previousQuietAt: Date?, motionSpeed: Double? = nil) -> Decision {
        guard camera.kind == .speed || camera.kind == .possibleSpeed else { return .warn(.redLight) }
        guard enabled else { return .warn(.quietOff) }
        guard let limit = camera.speedLimit?.metersPerSecond(at: now) else { return .warn(.limitUnavailable) }
        // Never average away or defer a reported speed above the threshold.
        if fix.speed.isFinite && fix.speed > limit { return .warn(.aboveLimit) }

        let interruption: WarningReason
        if !fix.isUsable(at: now) || !(0...maximumAge).contains(now.timeIntervalSince(fix.timestamp)) {
            interruption = .readingOutOfDate
        } else if !fix.speed.isFinite || fix.speed < 0 {
            interruption = .speedUnavailable
        } else if let accuracy = fix.speedAccuracy, (0...2).contains(accuracy) {
            return .quiet
        } else {
            interruption = .speedUncertain
        }

        // A displacement estimate can veto waiting, never establish Quiet.
        // Bound both sample spacing and delivery lag for buffered updates.
        if let previousQuietAt, (motionSpeed ?? 0) <= limit,
           (0...recoveryWindow).contains(fix.timestamp.timeIntervalSince(previousQuietAt)),
           (0...(maximumAge + recoveryWindow)).contains(now.timeIntervalSince(previousQuietAt)) {
            return .waitForSpeed
        }
        return .warn(interruption)
    }
}
