import AppIntents

public struct LittleRhythmShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogFeedIntent(),
            phrases: [
                "Zabeleži hranjenje u \(.applicationName)",
                "Log feed in \(.applicationName)",
            ],
            shortTitle: "Zabeleži hranjenje",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: LogDiaperIntent(),
            phrases: [
                "Zabeleži pelenu u \(.applicationName)",
                "Log diaper in \(.applicationName)",
            ],
            shortTitle: "Zabeleži pelenu",
            systemImageName: "leaf.fill"
        )
        AppShortcut(
            intent: StartSleepIntent(),
            phrases: [
                "Pokreni spavanje u \(.applicationName)",
                "Start sleep in \(.applicationName)",
            ],
            shortTitle: "Pokreni spavanje",
            systemImageName: "moon.zzz.fill"
        )
        AppShortcut(
            intent: StopSleepIntent(),
            phrases: [
                "Zaustavi spavanje u \(.applicationName)",
                "Stop sleep in \(.applicationName)",
            ],
            shortTitle: "Zaustavi spavanje",
            systemImageName: "sunrise.fill"
        )
        AppShortcut(
            intent: StartFeedTimerIntent(),
            phrases: [
                "Pokreni dojenje u \(.applicationName)",
                "Start nursing in \(.applicationName)",
            ],
            shortTitle: "Pokreni dojenje",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StopFeedTimerIntent(),
            phrases: [
                "Zaustavi dojenje u \(.applicationName)",
                "Stop nursing in \(.applicationName)",
            ],
            shortTitle: "Zaustavi dojenje",
            systemImageName: "checkmark.circle.fill"
        )
    }
}
