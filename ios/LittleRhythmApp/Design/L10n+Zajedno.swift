import Foundation
import LittleRhythmCore

public enum ZajednoErrorKind: Sendable {
    case offline
    case quotaExceeded
    case expiredInvite
    case other
}

extension L10n {
    // MARK: - Zajedno (PR B, FD #27)

    public var zajednoTitle: String { pick("Zajedno", "Together") }
    public var zajednoInviteAction: String { pick("Pozovi partnera", "Invite your partner") }
    public var zajednoInviteSubtitle: String {
        pick(
            "Oboje vidite iste zapise. Dnevna nega ostaje samo na ovom telefonu.",
            "You both see the same records. Daily care notes stay on this phone only."
        )
    }
    public var zajednoPrivacyReminder: String {
        pick("Dnevna nega ostaje samo na ovom telefonu.", "Daily care notes stay on this phone only.")
    }
    public var zajednoCloudKitPrivacyFootnote: String {
        pick(
            "Deli rutinu i beleške preko tvog privatnog iCloud-a; Dnevna nega se nikada ne šalje.",
            "Shares routine logs and notes via your private iCloud; Daily care is never uploaded."
        )
    }
    public var zajednoDisplayNamePrompt: String { pick("Kako da te zovemo?", "What should we call you?") }
    public var zajednoDisplayNamePlaceholder: String { pick("Tvoje ime", "Your name") }
    public var zajednoDisplayNameFootnote: String {
        pick(
            "Koristi se samo za potpis zapisa i zagrljaje.",
            "Used only for who logged an entry and for hugs."
        )
    }
    public var zajednoDisplayNameSaved: String { pick("Ime je sačuvano", "Name saved") }

    public func zajednoUnavailableMessage(for reason: ZajednoUnavailableReason) -> String {
        switch reason {
        case .noICloudAccount:
            return pick(
                "Za Zajedno su potrebna oba telefona prijavljena na iCloud.",
                "Together needs both phones signed in to iCloud."
            )
        case .restricted:
            return pick(
                "iCloud deljenje je ograničeno na ovom telefonu.",
                "iCloud sharing is restricted on this phone."
            )
        case .temporarilyUnavailable:
            return pick(
                "iCloud trenutno nije dostupan. Pokušaj ponovo kasnije.",
                "iCloud is temporarily unavailable. Please try again later."
            )
        }
    }

    public var zajednoRetryAction: String { pick("Proveri ponovo", "Check again") }
    public var zajednoCheckingICloudLabel: String { pick("Proveravam iCloud…", "Checking iCloud…") }
    public var zajednoConnectingLabel: String { pick("Povezujem se…", "Connecting…") }
    public var zajednoPreparingInviteLabel: String { pick("Pripremam pozivnicu…", "Preparing invite…") }
    public var zajednoWaitingTitle: String { pick("Poziv je spreman", "Invite is ready") }
    public var zajednoWaitingBody: String {
        pick(
            "Čekamo da druga osoba otvori pozivnicu. Dnevna nega ostaje samo na ovom telefonu.",
            "Waiting for the other phone to accept the invite. Daily care notes stay on this phone only."
        )
    }
    public var zajednoResendInviteAction: String { pick("Pošalji poziv ponovo", "Send invite again") }
    public var zajednoParticipantsHeader: String { pick("Povezani telefoni", "Connected phones") }
    public var zajednoThisPhoneTag: String { pick("ovaj telefon", "this phone") }
    public var zajednoStatusOff: String { pick("Isključeno · Pozovi partnera", "Off · Invite your partner") }
    public var zajednoStatusWaiting: String { pick("Čeka se prihvatanje poziva", "Waiting for partner") }
    public var zajednoStatusUnavailable: String { pick("iCloud nije dostupan", "iCloud unavailable") }

    public func zajednoFreshnessLine(clock: String) -> String {
        pick("Ažurirano u \(clock)", "Updated at \(clock)")
    }

    public var zajednoHugButton: String { pick("Pošalji zagrljaj", "Send a hug") }
    public var zajednoHugSentConfirmation: String { pick("Zagrljaj je poslat", "Hug sent") }

    public func zajednoHugReceived(senderName: String?, clock: String) -> String {
        if let senderName, !senderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return pick("\(senderName) ti šalje zagrljaj · \(clock)", "\(senderName) sent you a hug · \(clock)")
        }
        return pick("Stigao je zagrljaj · \(clock)", "A hug arrived · \(clock)")
    }

    public var zajednoHugAcknowledgeAction: String { pick("U redu", "Got it") }

    public func zajednoTimerConflictNotice(kind: ZajednoTimerKind, clock: String) -> String {
        switch kind {
        case .sleep:
            return pick(
                "San je već pokrenut na drugom telefonu u \(clock).",
                "Sleep was already started on the other phone at \(clock)."
            )
        case .feed:
            return pick(
                "Hranjenje je već pokrenuto na drugom telefonu u \(clock).",
                "Feed was already started on the other phone at \(clock)."
            )
        }
    }

    public var zajednoStopSharingAction: String { pick("Prestani deliti", "Stop sharing") }
    public var zajednoStopSharingKeepCopyNote: String {
        pick(
            "Oba telefona zadržavaju sve dosadašnje zapise.",
            "Both phones keep everything recorded so far."
        )
    }
    public var zajednoStopSharingRowSummary: String {
        pick(
            "Prestani deliti · Oba telefona zadržavaju sve dosadašnje zapise.",
            "Stop sharing · Both phones keep everything recorded so far."
        )
    }
    public var zajednoStopSharingConfirmTitle: String { pick("Prestani deliti?", "Stop sharing?") }
    public var zajednoStopSharingBanner: String {
        pick(
            "Deljenje je isključeno — svi zapisi su sačuvani na ovom telefonu.",
            "Sharing stopped — all records are kept on this phone."
        )
    }
    public var zajednoConnectedBanner: String {
        pick("Deljenje je uključeno", "Sharing is active")
    }
    public var zajednoSharePreviewTitle: String { pick("Pozivnica za Zajedno", "Together invite") }
    public var zajednoSharePreviewBody: String {
        pick(
            "Pošalji iCloud pozivnicu porukom. Oba telefona moraju biti prijavljena na iCloud.",
            "Send the iCloud invite link by message. Both phones need to be signed in to iCloud."
        )
    }
    public var zajednoShareUnavailableBody: String {
        pick(
            "Deljenje se uključuje kada se poveže iCloud sinhronizacija.",
            "iCloud sharing will be available once sync connects."
        )
    }
    public var zajednoActionError: String {
        pick(
            "Trenutno nije moguće ažurirati Zajedno. Pokušaj ponovo kasnije.",
            "Could not update Together right now. Please try again later."
        )
    }

    public func zajednoErrorMessage(for kind: ZajednoErrorKind) -> String {
        switch kind {
        case .offline:
            return pick(
                "Nema internet veze. Proveri Wi-Fi ili mobilne podatke pa pokušaj ponovo.",
                "No internet connection. Check Wi-Fi or cellular data and try again."
            )
        case .quotaExceeded:
            return pick(
                "iCloud skladište je puno. Oslobodi prostor u iCloud podešavanjima pa pokušaj ponovo.",
                "iCloud storage is full. Free up space in iCloud Settings and try again."
            )
        case .expiredInvite:
            return pick(
                "Pozivnica je istekla ili više ne važi. Zatraži novu pozivnicu.",
                "This invite has expired or is no longer valid. Ask for a new invite link."
            )
        case .other:
            return zajednoActionError
        }
    }
    public var zajednoSimulatePartnerJoinAction: String {
        pick("Simuliraj prihvatanje poziva", "Simulate partner accept")
    }
    public func zajednoConnectedPhonesCount(_ count: Int) -> String {
        let safe = max(1, count)
        let mod10 = safe % 10
        let mod100 = safe % 100
        let srWord: String
        if mod10 == 1 && mod100 != 11 {
            srWord = "\(safe) telefon povezan"
        } else if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            srWord = "\(safe) telefona povezana"
        } else {
            srWord = "\(safe) telefona povezano"
        }
        return pick(srWord, safe == 1 ? "1 phone connected" : "\(safe) phones connected")
    }
    public var zajednoHugAcknowledgedAnnouncement: String {
        pick("Zagrljaj je zatvoren", "Hug dismissed")
    }
    public var zajednoConflictDismissedNote: String {
        pick("Obaveštenje o tajmeru je zatvoreno", "Timer notice dismissed")
    }
    public var zajednoStopSharingAnnouncement: String {
        pick(
            "Deljenje je isključeno. Zapisi ostaju na ovom telefonu.",
            "Sharing stopped. Records stay on this phone."
        )
    }
    public var zajednoDismissConflictLabel: String {
        pick("Sakrij obaveštenje o tajmeru", "Dismiss timer notice")
    }
    public var zajednoAcknowledgeHugLabel: String {
        pick("Zatvori obaveštenje o zagrljaju", "Dismiss hug notice")
    }

    // MARK: - Opt-in Partner Alert Copy (Spec §2.3, wired in PR C)

    public func zajednoAlertSleepStart(clock: String) -> String {
        pick("San je počeo u \(clock). 🦔", "Sleep started at \(clock). 🦔")
    }
    public func zajednoAlertSleepEnd(clock: String, duration: String) -> String {
        pick("San je završen u \(clock) · \(duration).", "Sleep ended at \(clock) · \(duration).")
    }
    public func zajednoAlertFeedEnd(clock: String) -> String {
        pick("Hranjenje je završeno u \(clock).", "Feed ended at \(clock).")
    }
    public func zajednoAlertDiaper(clock: String) -> String {
        pick("Pelena zabeležena u \(clock).", "Nappy logged at \(clock).")
    }
}
