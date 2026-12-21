import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Build #1 rig asset names and unit-canvas anchors (`design/mascot/build1/README.md` → *Rig contract*).
enum MascotArt {
    static let floorY = 0.9574
    static let earLeftPivot = UnitPoint(x: 0.4706, y: 0.3443)
    static let earRightPivot = UnitPoint(x: 0.7779, y: 0.3193)
    static let cheeks = [UnitPoint(x: 0.54, y: 0.47), UnitPoint(x: 0.78, y: 0.455)]

    static func rig(_ part: String, night: Bool) -> String { "mascot_rig_\(part)_\(night ? "night" : "day")" }
    static func pose(_ pose: String, night: Bool) -> String { "mascot_pose_\(pose)_\(night ? "night" : "day")" }

    static func exists(_ name: String) -> Bool {
        #if canImport(UIKit)
        return UIImage(named: name) != nil
        #else
        return false
        #endif
    }
}

/// The Spec §7 belly breath as a stitchable Metal distortion, feet planted at the floor line.
struct MascotBellyBreath: ViewModifier {
    let swell: Double
    let center: UnitPoint
    let radius: CGSize
    let size: CGFloat

    func body(content: Content) -> some View {
        content.distortionEffect(
            ShaderLibrary.mascotBellyBreath(
                .float2(Float(size), Float(size)), .float2(Float(center.x), Float(center.y)),
                .float2(Float(radius.width), Float(radius.height)), .float(Float(MascotArt.floorY)),
                .float(Float(swell))
            ),
            maxSampleOffset: CGSize(width: size * 0.02, height: size * 0.02),
            isEnabled: swell > 0.0001
        )
    }
}

extension View {
    func mascotBellyBreath(_ swell: Double, sleeping: Bool, size: CGFloat) -> some View {
        modifier(
            MascotBellyBreath(
                swell: swell,
                center: sleeping ? UnitPoint(x: 0.52, y: 0.55) : UnitPoint(x: 0.63, y: 0.70),
                radius: sleeping ? CGSize(width: 0.40, height: 0.40) : CGSize(width: 0.20, height: 0.19),
                size: size
            )
        )
    }
}

/// Owns the lazily advancing `MascotRigSchedule`; sampled from a ≤ 30 Hz `TimelineView`, never observed.
@MainActor
final class MascotRigDriver {
    private var schedule: MascotRigSchedule
    private let origin = Date()

    init(policy: MascotRigPolicy) {
        schedule = MascotRigSchedule(policy: policy, seed: UInt64.random(in: 1...UInt64.max))
    }

    func seconds(_ date: Date) -> Double { date.timeIntervalSince(origin) }
    func update(policy: MascotRigPolicy) { schedule.update(policy: policy) }
    func sample(_ date: Date) -> MascotRigFrame { schedule.sample(at: seconds(date)) }
    func tap(conditions: MascotConditions) { schedule.tap(at: seconds(Date()), conditions: conditions) }
    /// The hedgehog notices a saved log `BedsideMoment.witnessDelaySeconds` after the save (bedside spec §4).
    func witness(conditions: MascotConditions) {
        schedule.witness(at: seconds(Date()) + BedsideMoment.witnessDelaySeconds, conditions: conditions)
    }
}

/// Layered rig: base → ears (anatomical pivots) → one eye patch, with belly warp, head tilt and blush.
struct MascotRigLayers: View {
    let frame: MascotRigFrame
    let night: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            layer("base")
            layer("ear_left").rotationEffect(.degrees(frame.earLeftDegrees), anchor: MascotArt.earLeftPivot)
            layer("ear_right").rotationEffect(.degrees(frame.earRightDegrees), anchor: MascotArt.earRightPivot)
            if frame.eyes != .open { layer("eyes_\(frame.eyes.rawValue)") }
            if frame.blushOpacity > 0 {
                ForEach(0..<MascotArt.cheeks.count, id: \.self) { index in
                    let cheek = MascotArt.cheeks[index]
                    Ellipse().fill(Color(hex: 0xE8957E)).frame(width: size * 0.08, height: size * 0.045)
                        .blur(radius: size * 0.012).opacity(frame.blushOpacity)
                        .position(x: cheek.x * size, y: cheek.y * size)
                }
            }
        }
        .frame(width: size, height: size)
        .mascotBellyBreath(frame.bellySwell, sleeping: false, size: size)
        .rotationEffect(.degrees(frame.headTiltDegrees), anchor: UnitPoint(x: 0.6, y: MascotArt.floorY))
    }

    private func layer(_ part: String) -> some View {
        Image(decorative: MascotArt.rig(part, night: night)).resizable().scaledToFit().frame(width: size, height: size)
    }
}

/// A full still (R1 idle, S1 sleep, or a P1/P2/R8 pose) that breathes as one piece.
struct MascotBreathingStill: View {
    let imageName: String
    let swell: Double
    let sleeping: Bool
    let size: CGFloat

    var body: some View {
        Image(decorative: imageName).resizable().scaledToFit().frame(width: size, height: size)
            .mascotBellyBreath(swell, sleeping: sleeping, size: size)
    }
}

/// Spec §7 "pause offscreen": Home's eager `ScrollView` never fires `onDisappear`, so on iOS 18+ the rig also
/// pauses when the hero is scrolled out of view. (iOS 17 keeps the onAppear/onDisappear + scene-phase rules.)
private struct MascotScrollVisibility: ViewModifier {
    @Binding var isVisible: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollVisibilityChange(threshold: 0.05) { isVisible = $0 }
        } else {
            content
        }
    }
}

extension View {
    func mascotScrollVisibility(_ isVisible: Binding<Bool>) -> some View {
        modifier(MascotScrollVisibility(isVisible: isVisible))
    }
}
