import RhythmDomain
import Testing

@Suite("Bottle amount rule (FL_L2_1)")
struct BottleAmountRuleTests {
    @Test("120 ml becomes 95 ml with one preset and one step")
    func correctsTheStudyCase() {
        #expect(BottleAmountRule.presetsMl(for: .ml) == [30, 60, 90, 120, 150, 180])
        #expect(BottleAmountRule.stepped(90, up: true, unit: .ml) == 95)
        #expect(BottleAmountRule.stepped(95, up: false, unit: .ml) == 90)
    }

    @Test("Without an amount the first step starts from 90 ml or 3 oz, never from zero")
    func startsFromTheMiddleWithoutAnAmount() {
        #expect(BottleAmountRule.stepped(nil, up: true, unit: .ml) == 95)
        #expect(BottleAmountRule.stepped(nil, up: false, unit: .ml) == 85)
        #expect(BottleAmountRule.stepped(nil, up: true, unit: .oz) == VolumeUnit.ozToMl(3.5))
    }

    @Test("Steps stop at the limits a save accepts", arguments: VolumeUnit.allCases)
    func staysInsideTheLimits(unit: VolumeUnit) {
        for isUp in [true, false] {
            var amount = 120
            while let next = BottleAmountRule.stepped(amount, up: isUp, unit: unit) {
                #expect(isUp ? next > amount : next < amount)
                #expect((EventValidator.minVolumeMl...EventValidator.maxVolumeMl).contains(next))
                amount = next
            }
            let last = unit == .ml ? (isUp ? 500 : 1) : VolumeUnit.ozToMl(isUp ? 16.5 : 0.5)
            #expect(amount == last)
        }
        // An amount beyond the last ounce step never moves the wrong way.
        #expect(BottleAmountRule.stepped(500, up: true, unit: .oz) == nil)
        #expect(BottleAmountRule.stepped(10, up: false, unit: .oz) == nil)
    }

    @Test("Ounce steps move from the number on screen: 4.1 oz to 4.6 oz")
    func ounceStepsFollowTheShownNumber() {
        #expect(BottleAmountRule.presetsMl(for: .oz) == [30, 59, 89, 118, 148, 177])
        #expect(BottleAmountRule.stepped(120, up: true, unit: .oz) == VolumeUnit.ozToMl(4.6))
        #expect(BottleAmountRule.stepped(118, up: false, unit: .oz) == VolumeUnit.ozToMl(3.5))
    }
}
