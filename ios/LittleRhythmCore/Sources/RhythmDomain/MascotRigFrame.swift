import Foundation

/// One rendered rig instant. Points are in unit canvas coordinates and shader angles are in radians.
public struct MascotRigFrame: Equatable, Sendable {
    public var bellySwell = 0.0
    public var eyes = MascotEyes.open
    public var earLeftDegrees = 0.0
    public var earRightDegrees = 0.0
    public var headTiltDegrees = 0.0
    public var blushOpacity = 0.0

    public internal(set) var chestRise = 0.0
    public internal(set) var spineSwell = 0.0
    public internal(set) var noseTwitch = 0.0
    public internal(set) var scaleX = 1.0
    public internal(set) var scaleY = 1.0
    public internal(set) var earLift = 0.0
    public internal(set) var bodyTiltDegrees = 0.0
    public internal(set) var heartProgress: Double?
    public internal(set) var heartPoseOpacity = 0.0
    var sleeping = false
    var night = false
    var breath = 0.0
    var tiltTrail = 0.0

    public init() {}

    public var floorY: Double { 0.9574 }
    public var spineCenter: SIMD2<Double> { SIMD2(sleeping ? 0.52 : 0.58, 0.55) }
    public var bellyCenter: SIMD2<Double> { sleeping ? spineCenter : SIMD2(0.63, 0.70) }
    public var bellyRadius: SIMD2<Double> { sleeping ? SIMD2(0.40, 0.40) : SIMD2(0.20, 0.19) }
    public var headPivot: SIMD2<Double> { SIMD2(0.62, 0.60) }
    public var bodyPivot: SIMD2<Double> { SIMD2(sleeping ? 0.52 : 0.60, floorY) }
    public var noseCenter: SIMD2<Double> { SIMD2(0.735, sleeping ? 0.57 : 0.475) }
    public var headTiltRadians: Double { min(3, max(-3, headTiltDegrees)) * .pi / 180 }
    public var spineTiltRadians: Double { spineSwell == 0 ? 0 : tiltTrail * .pi / 180 }
    public var bodyTiltRadians: Double { bodyTiltDegrees * .pi / 180 }

    public var shadowCenter: SIMD2<Double> {
        SIMD2((sleeping ? 0.52 : 0.56) + 0.04 * sin(bodyTiltRadians), floorY - 0.004)
    }
    public var shadowRadius: SIMD2<Double> {
        SIMD2((sleeping ? 0.40 : 0.30) * (1 - 0.5 * chestRise), sleeping ? 0.040 : 0.034)
    }
    public var shadowOpacity: Double { (night ? 0.28 : 0.15) * (1 - 0.12 * breath) }
    public var isWarping: Bool {
        chestRise != 0 || bellySwell != 0 || spineSwell != 0 || headTiltDegrees != 0
            || bodyTiltDegrees != 0 || noseTwitch != 0 || scaleX != 1 || scaleY != 1
    }

    mutating func clampUniforms() {
        headTiltDegrees = min(3, max(-3, headTiltDegrees))
        bodyTiltDegrees = min(1.6, max(-1.6, bodyTiltDegrees))
        chestRise = min(0.040, max(0, chestRise))
        spineSwell = min(0.010, max(-0.010, spineSwell))
        scaleX = min(1.03, max(0.97, scaleX))
        scaleY = min(1.03, max(0.97, scaleY))
    }
}
