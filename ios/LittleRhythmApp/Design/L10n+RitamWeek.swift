import Foundation
import LittleRhythmCore

/// Words of the weekly numbers in Ritam (`FD #32` Q14, `FL-R2`). Facts and their counts only: no advice, no
/// prediction, no target. Every number comes from `WeeklyChangeReport`.
extension L10n {
    var weekLongestTitle: String { pick("Najduži zabeleženi san", "Longest sleep logged") }
    var weekEveningsTitle: String { pick("Večeri sa 3+ hranjenja · 18–22 h", "Evenings with 3+ feeds · 18–22 h") }

    func weekCount(_ count: Int, of total: Int) -> String { pick("\(count) od \(total)", "\(count) of \(total)") }
    func weekNightsLogged(_ count: Int) -> String {
        pick("zabeleženo \(count) od 7 noći", "\(count) of 7 nights logged")
    }
    func weekEveningsLogged(_ count: Int) -> String {
        pick("zabeleženo \(count) od 7 večeri", "\(count) of 7 evenings logged")
    }

    /// `14.–20. dec` / `14–20 Dec`, read from the week's own first and last day.
    func weekRange(_ week: WeeklyChangeWeekRange, timeZone: TimeZone) -> String {
        guard let first = week.nights.first?.date, let last = week.nights.last?.date else { return "" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let months = pick(
            "jan feb mar apr maj jun jul avg sep okt nov dec", "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"
        ).split(separator: " ")
        func day(_ date: Date, month: Bool) -> String {
            let parts = calendar.dateComponents([.day, .month], from: date)
            let number = pick("\(parts.day ?? 1).", "\(parts.day ?? 1)")
            let index = (parts.month ?? 1) - 1
            return month && months.indices.contains(index) ? "\(number) \(months[index])" : number
        }
        let sameMonth = calendar.component(.month, from: first) == calendar.component(.month, from: last)
        return "\(day(first, month: !sameMonth))–\(day(last, month: true))"
    }

    func weekRangesSpoken(current: String, previous: String) -> String {
        pick("Ova nedelja \(current), prošla nedelja \(previous)", "This week \(current), the week before \(previous)")
    }
}
