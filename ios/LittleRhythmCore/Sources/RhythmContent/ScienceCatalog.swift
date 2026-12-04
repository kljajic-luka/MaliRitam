import Foundation
import RhythmDomain

/// Layer-2 peer-reviewed developmental science catalog (`Nauka` tab, Blumberg decoder,
/// safe sleep guidelines, and deterministic contextual micro-insights).
/// Strictly separated from Layer-1 personal observations and Layer-3 clinical advice.
public enum ScienceCatalog {
    public static let articles: [ScienceArticle] = [
        ScienceArticle(
            id: .fenton,
            titleSr: "Zašto novorođenče još nema ustaljen dnevni i noćni raspored",
            titleEn: "Why newborns don’t have a day-and-night schedule yet",
            attributionSr: "Dr André Fenton i dr Pascal Wallisch, New York University (NYU)",
            attributionEn: "Dr. André Fenton & Dr. Pascal Wallisch, New York University (NYU)",
            summarySr: "Prvih nedelja mozak tek gradi vezu između unutrašnjeg sata i ciklusa svetla i tame.",
            summaryEn:
                "In the early weeks, the newborn brain is still wiring its internal clock to light and dark cues.",
            paragraphsSr: [
                "Analiza više od šest miliona zapisa spavanja koju su sproveli dr André Fenton i dr Pascal Wallisch sa Univerziteta u Njujorku pokazuje da je u prvim nedeljama spavanje prirodno raspoređeno u kratkim blokovima tokom svih 24 sata.",
                "Unutrašnji biološki sat u hipotalamusu u početku još nije čvrsto povezan sa moždanim stablom koje pokreće budnost i san. Tokom prvih meseci, uz svakodnevno smenjivanje dnevnog svetla i mirne noćne tame, ta neuronska veza postepeno sazreva.",
                "Između trećeg i četvrtog meseca kod mnogih beba počinje jasnije izdvajanje dužih noćnih blokova, ali svaki ritam ostaje individualan i promenljiv.",
            ],
            paragraphsEn: [
                "Large-scale infant sleep-log research by Dr. André Fenton and Dr. Pascal Wallisch at New York University shows that newborn sleep is naturally distributed in short blocks around the entire 24-hour clock.",
                "Early in infancy, the circadian pacemaker in the hypothalamus is not yet tightly coupled to brainstem sleep-wake circuits. Over the first months, repeated exposure to natural daytime light and quiet nighttime darkness helps mature this biological bridge.",
                "Around three to four months, longer nighttime sleep stretches often begin to emerge, though timing varies widely from infant to infant.",
            ],
            takeawaySr: "Nepravilni blokovi u prvim nedeljama odražavaju nezreo biološki sat, a ne grešku u rutini.",
            takeawayEn:
                "Irregular blocks in the early weeks reflect a maturing biological clock, not a routine mistake."
        ),
        ScienceArticle(
            id: .blumberg,
            titleSr: "Aktivan san, trzaji i zvuci tokom spavanja",
            titleEn: "Active sleep, twitches, and newborn sleep sounds",
            attributionSr: "Dr Mark Blumberg, University of Iowa",
            attributionEn: "Dr. Mark Blumberg, University of Iowa",
            summarySr: "Oko polovine sna novorođenčeta čini aktivan REM san u kojem pokreti grade mapu tela u mozgu.",
            summaryEn:
                "Roughly half of newborn sleep is active REM sleep, where small movements help build a body map in the brain.",
            paragraphsSr: [
                "Istraživanja dr Marka Blumberga sa Univerziteta u Ajovi pokazuju da novorođenčad provode približno polovinu ukupnog vremena spavanja u aktivnom (REM) snu — znatno više nego odrasli.",
                "U toj fazi bebin mozak šalje kratke impulse ka mišićima prstiju, lica i udova. Svaki trzaj vraća povratni senzorni signal nazad u mozak i pomaže oblikovanju unutrašnje mape tela i pokreta.",
                "Zato su tiho stenjanje, kratki osmesi, nepravilno disanje u kratkim talasima ili poluotvoreni kapci često deo aktivnog sna, dok duboke pauze u disanju ili znaci nelagodnosti uvek zahtevaju pažnju pedijatra.",
            ],
            paragraphsEn: [
                "Research by Dr. Mark Blumberg at the University of Iowa demonstrates that newborns spend roughly half of total sleep time in active (REM) sleep — far more than adults.",
                "During active sleep, the developing brain sends brief motor signals to fingers, limbs, and facial muscles. Each twitch sends sensory feedback back to the cortex, helping map how the body moves.",
                "Quiet grunts, brief sleep smiles, periodic breathing pauses lasting just a few seconds, or half-open eyelids often belong to active sleep, whereas prolonged breathing pauses or signs of distress warrant prompt pediatric evaluation.",
            ],
            takeawaySr: "Mnogi tihi zvuci i kratki trzaji u snu deo su ranog senzomotornog razvoja.",
            takeawayEn: "Many brief twitches and soft noises during sleep are part of early sensorimotor development."
        ),
        ScienceArticle(
            id: .spencer,
            titleSr: "Kratke dnevne dremke i rano pamćenje",
            titleEn: "How short naps help early memories settle",
            attributionSr: "Dr Rebecca Spencer, University of Massachusetts Amherst",
            attributionEn: "Dr. Rebecca Spencer, University of Massachusetts Amherst",
            summarySr: "Mali kapacitet hipokampusa znači da mozak čestim kratkim dremkama premešta sveže utiske.",
            summaryEn:
                "Because the infant hippocampus has limited capacity, frequent short naps help transfer fresh impressions.",
            paragraphsSr: [
                "Rad dr Rebeke Spenser sa Univerziteta Masačusets Amherst objašnjava zašto odojčad u prvim mesecima često spavaju u kraćim dnevnim intervalima.",
                "Hipokampus — deo mozga zadužen za privremeno čuvanje novih iskustava — kod beba ima mali kapacitet. Kratke dremke i vretena spavanja prenose tek primljene zvuke, glasove i lica u dugoročnije kortikalne mreže.",
                "Kratka dnevna dremka od dvadesetak do četrdeset minuta zato može imati punu biološku ulogu, čak i kada ne traje satima.",
            ],
            paragraphsEn: [
                "Studies led by Dr. Rebecca Spencer at the University of Massachusetts Amherst help explain why young infants often sleep in short daytime stretches.",
                "The infant hippocampus — the brain region that temporarily holds new experiences — has a small storage buffer. Daytime naps and sleep spindles transfer recent voices, faces, and sensory input into longer-term cortical networks.",
                "Even a brief 20- to 40-minute daytime nap serves an active biological role in early learning.",
            ],
            takeawaySr: "Kratke dnevne dremke podržavaju konsolidaciju novih utisaka u mladom mozgu.",
            takeawayEn: "Short daytime naps help clear and consolidate fresh impressions in a young brain."
        ),
        ScienceArticle(
            id: .lampl,
            titleSr: "Češće večernje hranjenje i skokoviti rast",
            titleEn: "Evening cluster feeds and growth spurts",
            attributionSr: "Dr Michelle Lampl, Emory University",
            attributionEn: "Dr. Michelle Lampl, Emory University",
            summarySr: "Rast kod beba se ne odvija ravnomerno iz dana u dan, već u kratkim skokovima.",
            summaryEn: "Infant growth happens in brief bursts rather than a flat daily line.",
            paragraphsSr: [
                "Dugogodišnja merenja dr Mišel Lampl sa Univerziteta Emori pokazala su da bebe ne rastu ravnomerno svakog dana, već u kratkim biološkim skokovima nakon mirnijih perioda.",
                "U danima oko ovakvih promena često se beleži češće traženje dojke ili flašice, naročito u kasnim popodnevnim i večernjim satima. To je prolazna faza promenljivog tempa.",
                "Ako te brine unos tečnosti, broj mokrih pelena ili opšte stanje bebe, uvek razgovaraj sa pedijatrom ili patronažnom sestrom.",
            ],
            paragraphsEn: [
                "Longitudinal research by Dr. Michelle Lampl at Emory University revealed that infant physical growth is saltatory — occurring in rapid bursts separated by quieter plateaus.",
                "Around growth transitions, caregivers frequently notice temporary phases of closer-together evening feeds. These phases reflect shifting biological demand rather than a fixed rule.",
                "If you ever have questions about intake, wet diaper frequency, or overall comfort, consult a pediatrician or visiting nurse.",
            ],
            takeawaySr: "Prolazne faze češćeg večernjeg hranjenja česte su u periodima ubrzanog rasta.",
            takeawayEn: "Temporary phases of closer-together evening feeds commonly accompany rapid growth transitions."
        ),
        ScienceArticle(
            id: .safeSleep,
            titleSr: "Bezbedno spavanje i kada pozvati pedijatra",
            titleEn: "Safe sleep fundamentals and when to contact a pediatrician",
            attributionSr: "American Academy of Pediatrics (AAP) i Halo Beba / UNICEF Srbija",
            attributionEn: "American Academy of Pediatrics (AAP) & Halo Beba / UNICEF Serbia",
            summarySr: "Osnovne smernice za bezbedno okruženje za spavanje i jasni znaci za kontakt sa lekarom.",
            summaryEn: "Core safe-sleep positioning principles and clear signs for contacting medical care.",
            paragraphsSr: [
                "Smernice Američke akademije za pedijatriju (AAP) i savetovališta Halo Beba (UNICEF Srbija) preporučuju da beba spava isključivo na leđima, na čvrstoj i ravnoj podlozi u sopstvenom krevecu ili kolevci u sobi roditelja.",
                "U krevecu ne treba držati jastuke, mekane prekrivače, ogradice ni plišane igračke. Prijatna sobna temperatura je oko 20–22 °C, uz laganu vreću za spavanje odgovarajuće debljine.",
                "Aplikacija ne procenjuje zdravlje bebe. Kod povišene temperature, naglog smanjenja broja mokrih pelena, izrazite pospanosti ili otežanog disanja odmah kontaktiraj pedijatra.",
            ],
            paragraphsEn: [
                "Guidance from the American Academy of Pediatrics (AAP) and Halo Beba / UNICEF Serbia recommends placing infants on their back for every sleep on a firm, flat surface in their own crib or bassinet in the parents' room.",
                "Keep the sleep surface completely clear of pillows, loose blankets, bumper pads, and stuffed toys. A comfortable room temperature is roughly 20–22 °C using a properly fitted sleep sack.",
                "This app does not evaluate infant health. Contact a pediatrician promptly for fever, noticeably fewer wet diapers, marked lethargy, or breathing changes.",
            ],
            takeawaySr: "Na leđima, na čvrstoj i praznoj podlozi, u istoj sobi sa roditeljima.",
            takeawayEn: "On the back, on a firm and clear surface, in the parents' room.",
            externalLinks: [
                ScienceExternalLink(
                    titleSr: "Halo Beba — UNICEF Srbija",
                    titleEn: "Halo Beba — UNICEF Serbia",
                    url: "https://www.halobeba.rs/"
                ),
                ScienceExternalLink(
                    titleSr: "American Academy of Pediatrics (AAP)",
                    titleEn: "American Academy of Pediatrics (AAP)",
                    url: "https://www.aap.org/"
                ),
            ]
        ),
    ]

    public static let blumbergDecoderItems: [BlumbergDecoderItem] = [
        BlumbergDecoderItem(
            id: "twitch",
            labelSr: "Kratki trzaji prstiju ili nogu u snu",
            labelEn: "Brief finger or limb twitches during sleep",
            calmSummarySr: "Česta pojava u aktivnom (REM) snu",
            calmSummaryEn: "Common during active (REM) sleep",
            explanationSr:
                "Prema istraživanjima dr Marka Blumberga, kratki trzaji tokom aktivnog sna šalju povratne signale u mozak koji gradi mapu tela.",
            explanationEn:
                "In Dr. Mark Blumberg's research, brief twitches during active sleep send sensory feedback that helps the developing brain map body movement.",
            whenToCheckSr:
                "Obrati se pedijatru ako su pokreti ritmični, snažni, ne prestaju pri blagom dodiru ili su praćeni promenom boje kože.",
            whenToCheckEn:
                "Check with a pediatrician if movements are rhythmic, forceful, do not pause with gentle touch, or involve skin color changes."
        ),
        BlumbergDecoderItem(
            id: "grunting",
            labelSr: "Tiho stenjanje i meškoljenje",
            labelEn: "Soft grunting and squirming",
            calmSummarySr: "Često prati lakši san i varenje",
            calmSummaryEn: "Often accompanies light sleep and digestion",
            explanationSr:
                "Prelazak između ciklusa aktivnog sna i rad nezrelog sistema za varenje često proizvode tiho stenjanje bez potpunog buđenja.",
            explanationEn:
                "Transitions across active sleep cycles and an immature digestive tract frequently produce brief grunting without full waking.",
            whenToCheckSr:
                "Kontaktiraj pedijatra ako stenjanje prati svaki udah dok je beba budna, ako se nozdrve šire ili se koža između rebara uvlači.",
            whenToCheckEn:
                "Contact a pediatrician if grunting happens with every breath while awake, or if nostrils flare or chest skin pulls inward."
        ),
        BlumbergDecoderItem(
            id: "smiles",
            labelSr: "Kratki osmesi ili grimase zatvorenih očiju",
            labelEn: "Brief sleep smiles or facial grimaces",
            calmSummarySr: "Deo aktivne faze sna",
            calmSummaryEn: "Part of active sleep motor activity",
            explanationSr: "Tokom REM faze moždano stablo spontano aktivira mišiće lica kao deo ranog učenja motorike.",
            explanationEn:
                "During REM sleep, brainstem circuits spontaneously activate facial muscles as part of early motor practice.",
            whenToCheckSr:
                "Posavetuj se sa lekarom ako primetiš stalnu asimetriju lica dok je beba budna ili otežano sisanje.",
            whenToCheckEn:
                "Consult a doctor if you notice persistent facial asymmetry while awake or difficulty feeding."
        ),
        BlumbergDecoderItem(
            id: "breathing",
            labelSr: "Neujednačen ritam disanja u kratkim talasima",
            labelEn: "Brief cycles of uneven breathing pace",
            calmSummarySr: "Periodično disanje u prvim mesecima",
            calmSummaryEn: "Periodic breathing pattern in early infancy",
            explanationSr:
                "Kod novorođenčadi disanje u snu može nakratko da ubrza pa uspori na nekoliko sekundi dok se centri u moždanom stablu usklađuju.",
            explanationEn:
                "Newborn breathing during active sleep may briefly speed up and slow down for a few seconds as brainstem control matures.",
            whenToCheckSr:
                "Hitno potraži lekarsku pomoć ako pauza u disanju traje duže od 15–20 sekundi, ako usne poplave ili je disanje stalno ubrzano i naporno.",
            whenToCheckEn:
                "Seek urgent medical care if a breathing pause lasts longer than 15–20 seconds, lips look bluish, or breathing remains persistently rapid and labored."
        ),
        BlumbergDecoderItem(
            id: "half_eyes",
            labelSr: "Poluotvoreni kapci i pokreti očiju",
            labelEn: "Half-open eyelids and rapid eye movements",
            calmSummarySr: "Vidljivi znak aktivnog sna",
            calmSummaryEn: "Visible feature of active REM sleep",
            explanationSr:
                "Kapci se tokom aktivnog sna ponekad blago razdvoje dok se oči brzo pomeraju ispod njih, iako beba i dalje spava.",
            explanationEn:
                "Eyelids sometimes part slightly during active sleep while eyes move rapidly beneath them, even though the infant remains asleep.",
            whenToCheckSr:
                "Obrati se pedijatru ako primetiš stalno prevrtanje očiju u budnom stanju, crvenilo ili sekret iz oka.",
            whenToCheckEn:
                "Check with a pediatrician if eye rolling occurs persistently while awake, or if there is redness or eye discharge."
        ),
    ]

    public static let safeSleepRules: [SafeSleepRule] = [
        SafeSleepRule(
            id: "back_to_sleep",
            titleSr: "Uvek na leđima",
            titleEn: "Always on the back",
            detailSr: "Za svako dnevno i noćno spavanje bebu položi na leđa.",
            detailEn: "Place the baby on their back for every daytime nap and nighttime sleep."
        ),
        SafeSleepRule(
            id: "clear_firm_surface",
            titleSr: "Čvrsta i prazna podloga",
            titleEn: "Firm, flat, clear surface",
            detailSr: "Sopstveni krevetac ili kolevka u sobi roditelja, bez jastuka, ogradica, ćebadi i igračaka.",
            detailEn:
                "A separate crib or bassinet in the parents' room, free of pillows, bumpers, loose blankets, and toys."
        ),
        SafeSleepRule(
            id: "comfortable_temp",
            titleSr: "Prijatna temperatura i vreća",
            titleEn: "Comfortable temperature and sleep sack",
            detailSr: "Oko 20–22 °C u sobi, bez pretopljavanja i bez pokrivanja glave.",
            detailEn: "Keep the room around 20–22 °C, avoiding overheating or head coverings."
        ),
    ]

    public static let redFlagItems: [RedFlagItem] = [
        RedFlagItem(
            id: "fever",
            titleSr: "Temperatura >= 38,0 °C (posebno do 3 meseca)",
            titleEn: "Fever >= 38.0 °C (especially under 3 months)",
            detailSr:
                "Kod bebe mlađe od 3 meseca svaka rektalna ili izmerena povišena temperatura >= 38,0 °C zahteva hitan lekarski pregled.",
            detailEn: "Any temperature >= 38.0 °C in an infant under 3 months requires urgent medical evaluation."
        ),
        RedFlagItem(
            id: "fewer_wet_diapers",
            titleSr: "Izraženo manje mokrih pelena ili suva usta",
            titleEn: "Noticeably fewer wet diapers or dry mouth",
            detailSr:
                "Znatno ređe mokre pelene nego uobičajeno, tamniji urin ili suve usne znak su za kontakt sa pedijatrom.",
            detailEn:
                "Markedly fewer wet diapers than usual, dark urine, or dry lips are reasons to contact a pediatrician."
        ),
        RedFlagItem(
            id: "lethargy",
            titleSr: "Izrazita pospanost ili slab odgovor",
            titleEn: "Marked lethargy or poor responsiveness",
            detailSr: "Ako se beba neuobičajeno teško budi za hranjenje ili je izrazito mlitava, odmah se javi lekaru.",
            detailEn:
                "Seek immediate medical advice if the infant is unusually hard to wake for feeds or appears floppy."
        ),
        RedFlagItem(
            id: "feeding_breathing",
            titleSr: "Odbijanje obroka, uporno povraćanje ili otežano disanje",
            titleEn: "Refusing feeds, persistent vomiting, or labored breathing",
            detailSr:
                "Učestalo povraćanje u mlazu, odbijanje više uzastopnih obroka ili naporno disanje zahtevaju hitnu procenu lekara.",
            detailEn:
                "Forceful or persistent vomiting, refusing consecutive feeds, or labored breathing require urgent medical care."
        ),
    ]

    public static let allMicroInsights: [BrainMicroInsight] = [
        BrainMicroInsight(
            id: "insight-blumberg",
            articleId: .blumberg,
            researcherSr: "Dr Mark Blumberg",
            researcherEn: "Dr. Mark Blumberg",
            institutionSr: "University of Iowa",
            institutionEn: "University of Iowa",
            contextBadgeSr: "Dok beba spava",
            contextBadgeEn: "While baby sleeps",
            titleSr: "Kratki trzaji u snu grade mapu pokreta",
            titleEn: "Sleep twitches help build a motor map",
            bodySr:
                "Tokom aktivnog sna tihi pokreti prstiju i lica vraćaju senzorne signale u mozak koji uči koordinaciju.",
            bodyEn:
                "During active sleep, small finger and facial twitches send sensory signals that help the brain map movement."
        ),
        BrainMicroInsight(
            id: "insight-lampl",
            articleId: .lampl,
            researcherSr: "Dr Michelle Lampl",
            researcherEn: "Dr. Michelle Lampl",
            institutionSr: "Emory University",
            institutionEn: "Emory University",
            contextBadgeSr: "Češće hranjenje",
            contextBadgeEn: "Cluster feeding phase",
            titleSr: "Skokoviti rast menja tempo iz dana u dan",
            titleEn: "How growth spurts can change the daily rhythm",
            bodySr:
                "Rast se odvija u kratkim talasima, pa su dani sa češćim traženjem podoja ili flašice česta prolazna pojava.",
            bodyEn:
                "Infant growth happens in brief bursts, making temporary stretches of closer-together feeds a common transition."
        ),
        BrainMicroInsight(
            id: "insight-spencer",
            articleId: .spencer,
            researcherSr: "Dr Rebecca Spencer",
            researcherEn: "Dr. Rebecca Spencer",
            institutionSr: "UMass Amherst",
            institutionEn: "UMass Amherst",
            contextBadgeSr: "Kratke dremke",
            contextBadgeEn: "Short daytime naps",
            titleSr: "I kratka dremka čuva sveže utiske",
            titleEn: "Even a short nap helps memories settle",
            bodySr:
                "Zbog malog kapaciteta ranog hipokampusa, kraći dnevni odmori pomažu prenosu novih glasova i slika u pamćenje.",
            bodyEn:
                "With a small infant hippocampus buffer, shorter daytime naps help transfer new voices and faces into memory."
        ),
        BrainMicroInsight(
            id: "insight-fenton",
            articleId: .fenton,
            researcherSr: "Dr André Fenton",
            researcherEn: "Dr. André Fenton",
            institutionSr: "New York University",
            institutionEn: "New York University",
            contextBadgeSr: "Noćni mir",
            contextBadgeEn: "Night calm",
            titleSr: "Unutrašnji sat sazreva postepeno",
            titleEn: "How your baby’s body clock develops",
            bodySr:
                "U prvim mesecima veza između centra za svetlo i kola budnosti tek sazreva kroz mirnu noć i dnevnu svetlost.",
            bodyEn:
                "In early infancy, connections between light-sensing pathways and sleep circuits mature gradually across day and night."
        ),
        BrainMicroInsight(
            id: "insight-safe-sleep",
            articleId: .safeSleep,
            researcherSr: "AAP & Halo Beba",
            researcherEn: "AAP & Halo Beba",
            institutionSr: "UNICEF Srbija",
            institutionEn: "UNICEF Serbia",
            contextBadgeSr: "Bezbedan san",
            contextBadgeEn: "Safe sleep",
            titleSr: "Na leđima, na čvrstoj i praznoj podlozi",
            titleEn: "Back to sleep on a firm, clear surface",
            bodySr:
                "Svako spavanje na leđima, u sopstvenom krevecu bez jastuka i slobodnih prekrivača, predstavlja osnovu bezbednog okruženja.",
            bodyEn:
                "Every sleep on the back, on a firm mattress free of pillows and loose bedding, forms the foundation of safe sleep."
        ),
    ]

    public static func article(for id: ScienceArticleID) -> ScienceArticle {
        articles.first { $0.id == id } ?? articles[0]
    }

    public static func selectContextualInsights(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft?,
        activeFeed: ActiveFeedDraft?,
        now: Date,
        timeZone: TimeZone,
        babyId: UUID? = nil
    ) -> [BrainMicroInsight] {
        let activeEvents = events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
        var ordered: [BrainMicroInsight] = []

        func appendUnique(_ id: ScienceArticleID) {
            guard let insight = allMicroInsights.first(where: { $0.articleId == id }),
                !ordered.contains(where: { $0.articleId == id })
            else {
                return
            }
            ordered.append(insight)
        }

        let matchingActiveSleep: ActiveSleepDraft? = activeSleep.flatMap { draft in
            (babyId == nil || draft.babyId == babyId) ? draft : nil
        }
        let matchingActiveFeed: ActiveFeedDraft? = activeFeed.flatMap { draft in
            (babyId == nil || draft.babyId == babyId) ? draft : nil
        }

        if matchingActiveSleep != nil {
            appendUnique(.blumberg)
        }

        let ninetyMinAgo = now.addingTimeInterval(-90 * 60)
        let recentFeedsCount =
            activeEvents.filter {
                $0.kind == .feed && $0.occurredAtUtc >= ninetyMinAgo && $0.occurredAtUtc <= now
            }.count + (matchingActiveFeed != nil ? 1 : 0)
        if recentFeedsCount >= 2 {
            appendUnique(.lampl)
        }

        let twentyFourHoursAgo = now.addingTimeInterval(-24 * 3600)
        let shortNapCount = activeEvents.filter { event in
            guard case .sleep(let details) = event.payload else { return false }
            guard details.endedAtUtc >= twentyFourHoursAgo && event.occurredAtUtc <= now else { return false }
            let mins = details.endedAtUtc.timeIntervalSince(event.occurredAtUtc) / 60.0
            return mins >= 15.0 && mins <= 65.0
        }.count
        if shortNapCount >= 3 {
            appendUnique(.spencer)
        }

        if ThemeResolver.isNurseryNightHour(now, in: timeZone) {
            appendUnique(.fenton)
        }

        for defaultOrder in [ScienceArticleID.fenton, .blumberg, .spencer, .lampl, .safeSleep] {
            appendUnique(defaultOrder)
        }

        return ordered
    }
}
