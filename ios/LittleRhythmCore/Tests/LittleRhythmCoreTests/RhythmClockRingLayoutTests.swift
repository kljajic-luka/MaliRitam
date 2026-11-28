import Foundation
import RhythmDomain
import Testing

@Suite("Rhythm Clock Ring Layout")
struct RhythmClockRingLayoutTests {
    @Test("Today (index 0) sits on the outer ring with exact square center")
    func todaySelectedUsesOuterRingAndSquareCenter() {
        let layout = RhythmClockRingLayout(containerWidth: 340, containerHeight: 340)

        #expect(layout.side == 340)
        #expect(layout.centerX == 170)
        #expect(layout.centerY == 170)
        #expect(layout.radius(forRingIndex: 0) == layout.outerRadius)
        #expect(abs(layout.outerRadius - (170.0 - 340.0 * 0.09)) < 0.0001)
    }

    @Test("Non-square GeometryReader sizes (340x300 and 300x340) yield identical square center and radii")
    func nonSquareProxySizesMatchSquareCanvasGeometry() {
        let wide = RhythmClockRingLayout(containerWidth: 340, containerHeight: 300)
        let tall = RhythmClockRingLayout(containerWidth: 300, containerHeight: 340)
        let square = RhythmClockRingLayout(containerWidth: 300, containerHeight: 300)

        #expect(wide == square)
        #expect(tall == square)
        #expect(wide.side == 300)
        #expect(wide.centerX == 150)
        #expect(wide.centerY == 150)
        #expect(tall.centerX == 150)
        #expect(tall.centerY == 150)
        for ringIndex in 0..<square.ringCount {
            #expect(wide.radius(forRingIndex: ringIndex) == square.radius(forRingIndex: ringIndex))
            #expect(tall.radius(forRingIndex: ringIndex) == square.radius(forRingIndex: ringIndex))
        }
    }

    @Test("Older day selection maps to exact inner ring radii and clamps out-of-bounds indices")
    func olderDayInnerRingRadiiAndClamping() {
        let layout = RhythmClockRingLayout(containerWidth: 340, containerHeight: 340, ringCount: 7)

        let todayRadius = layout.radius(forRingIndex: 0)
        let yesterdayRadius = layout.radius(forRingIndex: 1)
        let dayThreeRadius = layout.radius(forRingIndex: 3)
        let oldestRadius = layout.radius(forRingIndex: 6)

        #expect(abs((todayRadius - yesterdayRadius) - layout.ringStep) < 0.0001)
        #expect(abs((todayRadius - dayThreeRadius) - (layout.ringStep * 3.0)) < 0.0001)
        #expect(abs(oldestRadius - layout.innerHoleRadius) < 0.0001)
        #expect(layout.radius(forRingIndex: -2) == todayRadius)
        #expect(layout.radius(forRingIndex: 99) == oldestRadius)
    }
}
