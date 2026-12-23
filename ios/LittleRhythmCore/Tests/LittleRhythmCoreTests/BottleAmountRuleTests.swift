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

    @Test("Ounce steps come back to the amount the sheet opened with", arguments: [1, 5, 119, 120, 121, 250, 487, 500])
    func ounceStepsReturnToTheStart(start: Int) {
        for isUp in [true, false] {
            for count in 1...4 {
                var amount: Int? = start
                var taken = 0
                while taken < count,
                    let next = BottleAmountRule.stepped(amount, up: isUp, unit: .oz, startingFrom: start)
                {
                    amount = next
                    taken += 1
                }
                // A step cut short by a limit has no equal step back.
                guard taken == count, let turned = amount, (15...485).contains(turned) else { continue }
                for _ in 0..<count {
                    amount = BottleAmountRule.stepped(amount, up: !isUp, unit: .oz, startingFrom: start)
                }
                #expect(amount == start, "\(count) steps \(isUp ? "up" : "down") and back")
            }
        }
        // Without a start the step only knows the number on screen, as before.
        #expect(BottleAmountRule.stepped(136, up: false, unit: .oz) == VolumeUnit.ozToMl(4.1))
    }
}
