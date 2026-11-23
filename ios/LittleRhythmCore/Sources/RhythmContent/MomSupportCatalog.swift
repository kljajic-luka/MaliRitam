import Foundation
import RhythmDomain

/// Warm, optional, non-clinical micro-notes directed strictly at supporting the caregiver.
/// Never grades the baby, never evaluates adequacy, and never assumes baby gender.
public struct MomSupportNote: Identifiable, Equatable, Sendable {
    public let id: String
    public let textSr: String
    public let textEn: String

    public init(id: String, textSr: String, textEn: String) {
        self.id = id
        self.textSr = textSr
        self.textEn = textEn
    }

    public func text(for locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return textSr
        case .en:
            return textEn
        }
    }
}

public enum MomSupportCatalog {
    public static let allNotes: [MomSupportNote] = [
        MomSupportNote(
            id: "water-sip",
            textSr: "Zabeleženo. Uzmi gutljaj vode dok možeš.",
            textEn: "Saved. Take a sip of water when you have a free moment."
        ),
        MomSupportNote(
            id: "one-thing-less",
            textSr: "Ne moraš sve da držiš u glavi — ovaj zapis sada čuva vreme umesto tebe.",
            textEn: "You do not have to hold everything in your head — this note keeps the time for you."
        ),
        MomSupportNote(
            id: "one-entry-enough",
            textSr: "Dovoljan je i samo jedan unos kada ti zatreba.",
            textEn: "Even a single entry whenever you need it is enough."
        ),
        MomSupportNote(
            id: "drop-shoulders",
            textSr: "Zapis je sačuvan. Spusti ramena i udahni mirno.",
            textEn: "Entry saved. Drop your shoulders and take one slow breath."
        ),
        MomSupportNote(
            id: "ask-help",
            textSr: "Ako je neko od poverenja pored tebe, slobodno zatraži pet minuta predaha.",
            textEn: "If someone you trust is nearby, it is okay to ask for five quiet minutes."
        ),
        MomSupportNote(
            id: "quiet-night",
            textSr: "Mirna noć se gradi korak po korak — ne moraš sve da pratiš da bi bilo dovoljno.",
            textEn: "Quiet nights happen one step at a time — you do not need to log everything."
        ),
        MomSupportNote(
            id: "gap-ok",
            textSr: "Pauza u beleženju je sasvim u redu. Nastavljaš onda kada tebi odgovara.",
            textEn: "Gaps in logging are completely fine. Pick up whenever it helps you."
        ),
        MomSupportNote(
            id: "shared-load",
            textSr: "Kada predaš smenu drugoj odrasloj osobi, osloni se na ovaj pregled i odmori se.",
            textEn: "When handing off a shift to another adult, let this view carry the memory so you can rest."
        ),
        MomSupportNote(
            id: "gentle-pace",
            textSr: "Tvoj mir i tvoj tempo su jednako važni kao i svaka beleška.",
            textEn: "Your calm and your own pace matter just as much as any note."
        ),
        MomSupportNote(
            id: "warm-drink",
            textSr: "Sačuvano. Ako uspeš, napravi sebi topao čaj ili kratko protegni leđa.",
            textEn: "Saved. If you get a moment, make yourself a warm drink or stretch your back."
        ),
        MomSupportNote(
            id: "no-perfection",
            textSr: "Ovaj dnevnik ne traži savršenstvo — služi tebi samo onda kada olakšava dan ili noć.",
            textEn: "This log never expects perfection — it is only here to make your day or night easier."
        ),
        MomSupportNote(
            id: "trust-yourself",
            textSr: "Zabeleženo za kasnije, da se ne preispituješ u polusnu.",
            textEn: "Saved for later, so you do not have to second-guess yourself half-asleep."
        ),
        MomSupportNote(
            id: "unclench-jaw",
            textSr: "Opusti vilicu i dlanove na par sekundi — ovaj trenutak može da bude sasvim spor.",
            textEn: "Unclench your jaw and hands for a few seconds — this moment can stay slow."
        ),
        MomSupportNote(
            id: "no-memory-tax",
            textSr: "Papir pamti umesto tebe. Ne moraš u tri ujutru da računaš koliko je prošlo.",
            textEn: "The notebook remembers for you. You do not need to do mental math at three in the morning."
        ),
        MomSupportNote(
            id: "small-pause",
            textSr: "Kratak predah pored prozora ili gutljaj tople vode ume da vrati dah.",
            textEn: "A brief pause by a window or a warm sip can bring back a steady breath."
        ),
        MomSupportNote(
            id: "kind-to-self",
            textSr: "Učiš zajedno sa bebom, iz dana u dan — blagost prema sebi je deo brige.",
            textEn: "You are learning alongside the baby day by day — gentleness toward yourself matters too."
        ),
        MomSupportNote(
            id: "night-shift-quiet",
            textSr: "Noć je tiha. Dovoljno je da zabeležiš samo ono što želiš da ujutru bude pri ruci.",
            textEn: "Night is quiet. Only note what you want waiting for you in the morning."
        ),
        MomSupportNote(
            id: "daylight-shift",
            textSr: "Kada se smena promeni, podaci su spremni — možeš mirno da sklopiš oči.",
            textEn: "When the shift turns over, the notes are ready — you can close your eyes in peace."
        )
    ]

    public static func note(forIndex index: Int) -> MomSupportNote {
        precondition(!allNotes.isEmpty)
        let safeIndex = ((index % allNotes.count) + allNotes.count) % allNotes.count
        return allNotes[safeIndex]
    }

    public static func nextNote(after currentId: String?) -> MomSupportNote {
        guard let currentId,
              let idx = allNotes.firstIndex(where: { $0.id == currentId }) else {
            return allNotes[0]
        }
        return note(forIndex: idx + 1)
    }
}
