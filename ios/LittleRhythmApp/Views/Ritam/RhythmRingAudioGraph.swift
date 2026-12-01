import Foundation
import LittleRhythmCore
import SwiftUI

#if canImport(Accessibility)
import Accessibility

/// VoiceOver Audio Graph descriptor (`AXChartDescriptorRepresentable`, Spec §6.2)
/// exposing the 24-hour Concept C ring's hourly sleep distribution as a navigable sonic contour.
struct RhythmRingAudioGraphDescriptor: AXChartDescriptorRepresentable {
    let title: String
    let summary: String
    let xAxisTitle: String
    let yAxisTitle: String
    let seriesName: String
    let noSleepLabel: String
    let hourlySleepMinutes: [Int]

    func makeChartDescriptor() -> AXChartDescriptor {
        let xAxis = AXNumericDataAxisDescriptor(
            title: xAxisTitle,
            range: 0.0...23.0,
            gridlinePositions: [0.0, 6.0, 12.0, 18.0, 23.0]
        ) { value in
            let hour = min(23, max(0, Int(value.rounded())))
            return String(format: "%02d:00", hour)
        }

        let yAxis = AXNumericDataAxisDescriptor(
            title: yAxisTitle,
            range: 0.0...60.0,
            gridlinePositions: [0.0, 30.0, 60.0]
        ) { value in
            let mins = min(60, max(0, Int(value.rounded())))
            return "\(mins) min"
        }

        let points: [AXDataPoint] = (0..<24).map { hour in
            let minutes = hour < hourlySleepMinutes.count ? hourlySleepMinutes[hour] : 0
            let hourRange = String(format: "%02d:00–%02d:00", hour, (hour + 1) % 24)
            let spokenMinutes = minutes == 0 ? noSleepLabel.lowercased() : "\(minutes) min"
            return AXDataPoint(x: Double(hour), y: Double(minutes), label: "\(hourRange), \(spokenMinutes)")
        }

        let series = AXDataSeriesDescriptor(name: seriesName, isContinuous: false, dataPoints: points)
        return AXChartDescriptor(title: title, summary: summary, xAxis: xAxis, yAxis: yAxis, series: [series])
    }
}

struct RhythmRingAudioGraphModifier: ViewModifier {
    let descriptor: RhythmRingAudioGraphDescriptor
    func body(content: Content) -> some View { content.accessibilityChartDescriptor(descriptor) }
}
#endif
