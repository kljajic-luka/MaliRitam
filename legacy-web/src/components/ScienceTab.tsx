"use client";

import React, { useState } from "react";
import {
  Activity,
  BookOpen,
  Brain,
  CheckCircle2,
  ChevronDown,
  Clock,
  ShieldCheck,
  Sparkles,
  Stethoscope,
  TrendingUp,
} from "lucide-react";

interface ScienceTabProps {
  initialExpandedId?: string | null;
}

interface DecoderSymptom {
  id: string;
  label: string;
  verdict: string;
  explanation: string;
}

const BLUMBERG_SYMPTOMS: DecoderSymptom[] = [
  {
    id: "twitch",
    label: "Trzaji ruku, nogu i lica",
    verdict: "Potpuno normalno i zdravo",
    explanation:
      "Dr Mark Blumberg naziva ove trzaje „sonarnim signalima” mozga. Dok novorođenče spava u aktivnom snu (faza brzog pokreta očiju), moždano stablo šalje kratke impulse do pojedinačnih mišića i čeka povratnu informaciju iz zglobova — tako gradi mapu sopstvenog tela.",
  },
  {
    id: "grunting",
    label: "Stenjanje, šmrcanje i krkljanje",
    verdict: "Veoma često kod beba od mesec dana",
    explanation:
      "Novorođenčad su iznenađujuće glasni spavači. Njihovi disajni putevi su sitni, a mišići stomaka i dijafragme tek uče kako da usklade varenje i disanje. Ako je beba zatvorenih očiju, mirne boje kože i ne plače zaista, verovatno i dalje mirno spava — nije potrebno odmah je podizati.",
  },
  {
    id: "smiles",
    label: "Iznenadni osmesi i grimase u snu",
    verdict: "Prelep znak sazrevanja",
    explanation:
      "Refleksni osmesi, nabiranje čela i pokreti sisanja u snu deo su iste nežne vežbe mišića lica tokom aktivnog sna, koji čini čak polovinu ukupnog sna novorođenčeta.",
  },
  {
    id: "breathing",
    label: "Ubrzano pa kratko tiho disanje",
    verdict: "Tipično ritmično disanje novorođenčeta",
    explanation:
      "U prvim mesecima normalno je da beba nekoliko sekundi diše brže, a zatim sporije ili napravi kratku pauzu od par sekundi. Dokle god je boja kože ružičasta i beba deluje opušteno, to je znak sazrevanja centra za disanje.",
  },
  {
    id: "half-eyes",
    label: "Oči napola otvorene ili kolutanje",
    verdict: "Normalno za aktivan san",
    explanation:
      "Brzi pokreti očiju iza kapaka ponekad nakratko odškrinu kapke dok beba čvrsto spava. Nakon nekoliko minuta ulazi u miran, dublji san i kapci se potpuno zatvaraju.",
  },
];

export function ScienceTab({ initialExpandedId }: ScienceTabProps) {
  const [openCards, setOpenCards] = useState<Record<string, boolean>>({
    fenton: initialExpandedId ? initialExpandedId === "fenton" : true,
    blumberg: initialExpandedId ? initialExpandedId === "blumberg" : true,
    spencer: initialExpandedId === "spencer",
    lampl: initialExpandedId === "lampl",
    aap: initialExpandedId === "aap",
  });

  const [selectedSymptom, setSelectedSymptom] = useState<string>("twitch");

  const toggle = (id: string) => {
    setOpenCards((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const activeSymptom =
    BLUMBERG_SYMPTOMS.find((s) => s.id === selectedSymptom) ??
    BLUMBERG_SYMPTOMS[0];

  return (
    <div className="space-y-4">
      <header className="nursery-card p-5 sm:p-6">
        <div className="flex items-start gap-3.5">
          <div className="w-11 h-11 rounded-2xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center shrink-0">
            <BookOpen
              className="w-5 h-5"
              strokeWidth={1.75}
              aria-hidden="true"
            />
          </div>
          <div>
            <h1 className="font-editorial text-2xl font-semibold text-[var(--text)]">
              Nauka koja donosi mir
            </h1>
            <p className="mt-2 text-base leading-relaxed text-[var(--text-muted)]">
              Ono što u 3 ujutru deluje zbunjujuće — kratke dremke, trzaji,
              večernja glad — zapravo su prelepi dokazi da njegov mozak i telo
              rade tačno ono što priroda traži u prvom mesecu. Zasnovano na
              istraživanjima iz dokumentarnog serijala „Babies” (Epizoda 5: San)
              i smernicama Američke akademije pedijatara.
            </p>
          </div>
        </div>
      </header>

      {/* 1. Dr André Fenton & Dr Pascal Wallisch */}
      <article className="nursery-card overflow-hidden">
        <button
          type="button"
          onClick={() => toggle("fenton")}
          aria-expanded={Boolean(openCards.fenton)}
          className="w-full p-5 flex items-center justify-between gap-3 text-left cursor-pointer hover:bg-[var(--surface-subtle)]/50 transition-colors"
        >
          <div className="flex items-start gap-3.5 min-w-0">
            <span className="w-11 h-11 rounded-xl bg-[var(--slate-soft)] text-[var(--slate)] inline-flex items-center justify-center shrink-0 mt-0.5">
              <Clock className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
            </span>
            <div className="min-w-0">
              <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
                Zašto beba od mesec dana još nema raspored
              </h2>
              <p className="text-sm font-medium text-[var(--text-muted)] mt-1">
                Dr André Fenton i Dr Pascal Wallisch · Univerzitet u Njujorku
              </p>
            </div>
          </div>
          <ChevronDown
            className={`w-5 h-5 text-[var(--text-muted)] shrink-0 transition-transform duration-200 ${
              openCards.fenton ? "rotate-180" : ""
            }`}
            strokeWidth={1.75}
            aria-hidden="true"
          />
        </button>

        {openCards.fenton && (
          <div className="px-5 pb-5 pt-2 space-y-3.5 text-base leading-relaxed text-[var(--text-muted)] border-t border-[var(--border)]/60">
            <p className="pt-2">
              U najvećoj studiji te vrste, istraživači iz Njujorka analizirali
              su preko{" "}
              <strong className="text-[var(--text)] font-semibold">
                6 miliona beleški sna
              </strong>{" "}
              kod beba. Kada se san jednomesečne bebe prikaže na krugu od 24
              sata, dobija se slika koju naučnici zovu „lepa nasumičnost” —
              kratki blokovi od 40 minuta do 3 sata raspoređeni podjednako danju
              i noću.
            </p>
            <p>
              Razlog je čista biologija mozga: u prvom mesecu{" "}
              <strong className="text-[var(--text)] font-semibold">
                hipotalamus
              </strong>{" "}
              (unutrašnji biološki sat) još nije povezan stabilnim mostom sa{" "}
              <strong className="text-[var(--text)] font-semibold">
                moždanim stablom
              </strong>{" "}
              (prekidačem za san i budnost). Taj most se ubrzano izgrađuje oko
              3. i 4. meseca, kada beba prirodno počinje da razlikuje dan od
              noći.
            </p>
            <div className="rounded-2xl bg-[var(--sage-soft)] p-4 text-[var(--sage-text)] text-base font-medium leading-relaxed">
              Šta to znači za tebe, mama: ako spava u nepravilnim razmacima, ne
              radiš ništa pogrešno. Njegov mozak se razvija tačno po planu.
            </div>
          </div>
        )}
      </article>

      {/* 2. Dr Mark Blumberg — Interactive "Da li je ovo normalno?" decoder */}
      <article className="nursery-card overflow-hidden">
        <button
          type="button"
          onClick={() => toggle("blumberg")}
          aria-expanded={Boolean(openCards.blumberg)}
          className="w-full p-5 flex items-center justify-between gap-3 text-left cursor-pointer hover:bg-[var(--surface-subtle)]/50 transition-colors"
        >
          <div className="flex items-start gap-3.5 min-w-0">
            <span className="w-11 h-11 rounded-xl bg-[var(--terracotta-soft)] text-[var(--terracotta)] inline-flex items-center justify-center shrink-0 mt-0.5">
              <Activity
                className="w-5 h-5"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            </span>
            <div className="min-w-0">
              <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
                Zašto se trza, stenje i smeši u snu
              </h2>
              <p className="text-sm font-medium text-[var(--text-muted)] mt-1">
                Dr Mark Blumberg · Univerzitet u Ajovi · Provera „Da li je ovo
                normalno?”
              </p>
            </div>
          </div>
          <ChevronDown
            className={`w-5 h-5 text-[var(--text-muted)] shrink-0 transition-transform duration-200 ${
              openCards.blumberg ? "rotate-180" : ""
            }`}
            strokeWidth={1.75}
            aria-hidden="true"
          />
        </button>

        {openCards.blumberg && (
          <div className="px-5 pb-5 pt-3 space-y-4 border-t border-[var(--border)]/60">
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              Dodirni ponašanje koje upravo primećuješ kod bebe za brzu i mirnu
              naučnu potvrdu u 3 ujutru:
            </p>

            <div
              className="flex flex-wrap gap-2"
              role="tablist"
              aria-label="Ponašanja bebe u snu"
            >
              {BLUMBERG_SYMPTOMS.map((item) => {
                const selected = item.id === activeSymptom.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    role="tab"
                    aria-selected={selected}
                    onClick={() => setSelectedSymptom(item.id)}
                    className={`min-h-11 px-4 py-2.5 rounded-2xl text-sm font-semibold border transition-all cursor-pointer text-left ${
                      selected
                        ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                        : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)] hover:border-[var(--border-strong)]"
                    }`}
                  >
                    {item.label}
                  </button>
                );
              })}
            </div>

            <div
              role="tabpanel"
              className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-2.5"
            >
              <div className="inline-flex items-center gap-2 text-sm font-semibold px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)]">
                <CheckCircle2
                  className="w-4 h-4 shrink-0"
                  strokeWidth={2}
                  aria-hidden="true"
                />
                <span>{activeSymptom.verdict}</span>
              </div>
              <p className="text-base leading-relaxed text-[var(--text)]">
                {activeSymptom.explanation}
              </p>
            </div>
          </div>
        )}
      </article>

      {/* 3. Dr Rebecca Spencer */}
      <article className="nursery-card overflow-hidden">
        <button
          type="button"
          onClick={() => toggle("spencer")}
          aria-expanded={Boolean(openCards.spencer)}
          className="w-full p-5 flex items-center justify-between gap-3 text-left cursor-pointer hover:bg-[var(--surface-subtle)]/50 transition-colors"
        >
          <div className="flex items-start gap-3.5 min-w-0">
            <span className="w-11 h-11 rounded-xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center shrink-0 mt-0.5">
              <Brain className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
            </span>
            <div className="min-w-0">
              <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
                Zašto česte kratke dremke pokreću učenje
              </h2>
              <p className="text-sm font-medium text-[var(--text-muted)] mt-1">
                Dr Rebecca Spencer · Univerzitet Masačusets
              </p>
            </div>
          </div>
          <ChevronDown
            className={`w-5 h-5 text-[var(--text-muted)] shrink-0 transition-transform duration-200 ${
              openCards.spencer ? "rotate-180" : ""
            }`}
            strokeWidth={1.75}
            aria-hidden="true"
          />
        </button>

        {openCards.spencer && (
          <div className="px-5 pb-5 pt-3 space-y-3.5 text-base leading-relaxed text-[var(--text-muted)] border-t border-[var(--border)]/60">
            <p>
              Kod odraslih, hipokampus (deo mozga za privremeno pamćenje) može
              ceo dan da skuplja utiske i čeka noćni san. Kod novorođenčeta,
              hipokampus je veoma mali i napuni se već posle 40 do 60 minuta
              budnosti.
            </p>
            <p>
              Istraživanja dr Rebecce Spencer pokazuju da tokom svake kratke
              dremke bebin mozak stvara takozvana{" "}
              <strong className="text-[var(--text)] font-semibold">
                vretena sna
              </strong>{" "}
              — kratke moždane talase koji prebacuju nove utiske (tvoje lice,
              glas, miris i dodir) u dugoročno pamćenje i prave mesto za novo
              učenje.
            </p>
            <div className="rounded-2xl bg-[var(--sage-soft)] p-4 text-[var(--sage-text)] text-base font-medium leading-relaxed">
              Kratke dremke od 30 do 50 minuta nisu „loš san” — one su biološko
              punjenje baterije za bebin mozak.
            </div>
          </div>
        )}
      </article>

      {/* 4. Dr Michelle Lampl */}
      <article className="nursery-card overflow-hidden">
        <button
          type="button"
          onClick={() => toggle("lampl")}
          aria-expanded={Boolean(openCards.lampl)}
          className="w-full p-5 flex items-center justify-between gap-3 text-left cursor-pointer hover:bg-[var(--surface-subtle)]/50 transition-colors"
        >
          <div className="flex items-start gap-3.5 min-w-0">
            <span className="w-11 h-11 rounded-xl bg-[var(--terracotta-soft)] text-[var(--terracotta)] inline-flex items-center justify-center shrink-0 mt-0.5">
              <TrendingUp
                className="w-5 h-5"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            </span>
            <div className="min-w-0">
              <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
                Klaster hranjenje i nagli skokovi u rastu
              </h2>
              <p className="text-sm font-medium text-[var(--text-muted)] mt-1">
                Dr Michelle Lampl · Univerzitet Emori
              </p>
            </div>
          </div>
          <ChevronDown
            className={`w-5 h-5 text-[var(--text-muted)] shrink-0 transition-transform duration-200 ${
              openCards.lampl ? "rotate-180" : ""
            }`}
            strokeWidth={1.75}
            aria-hidden="true"
          />
        </button>

        {openCards.lampl && (
          <div className="px-5 pb-5 pt-3 space-y-3.5 text-base leading-relaxed text-[var(--text-muted)] border-t border-[var(--border)]/60">
            <p>
              Dr Michelle Lampl je decenijama merila bebe iz dana u dan i
              otkrila da bebe ne rastu ravnomerno svakog dana — već u{" "}
              <strong className="text-[var(--text)] font-semibold">
                naglim skokovima rasta
              </strong>
              , kada za samo jedan do dva dana mogu porasti i po nekoliko
              milimetara!
            </p>
            <p>
              Neposredno pred takav skok (često oko 3. i 6. nedelje), bebe imaju
              nemirnije i gladnije večeri (češći podoji na 45–60 minuta), a
              zatim dane kada spavaju duže nego obično. To je prirodan način da
              telo obezbedi dodatnu energiju i luči hormon rasta tokom sna.
            </p>
            <div className="rounded-2xl bg-[var(--terracotta-soft)] p-4 text-[var(--terracotta-text)] text-base font-medium leading-relaxed">
              Dokle god ima 5–6 ili više mokrih pelena u 24 sata, večernje
              traženje grudi ili flašice je znak rasta, a ne nedostatka mleka.
            </div>
          </div>
        )}
      </article>

      {/* 5. Bezbedan san i miran podsetnik za pedijatra */}
      <article className="nursery-card overflow-hidden">
        <button
          type="button"
          onClick={() => toggle("aap")}
          aria-expanded={Boolean(openCards.aap)}
          className="w-full p-5 flex items-center justify-between gap-3 text-left cursor-pointer hover:bg-[var(--surface-subtle)]/50 transition-colors"
        >
          <div className="flex items-start gap-3.5 min-w-0">
            <span className="w-11 h-11 rounded-xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center shrink-0 mt-0.5">
              <ShieldCheck
                className="w-5 h-5"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            </span>
            <div className="min-w-0">
              <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
                Bezbedan san i miran podsetnik za pedijatra
              </h2>
              <p className="text-sm font-medium text-[var(--text-muted)] mt-1">
                Smernice Američke akademije pedijatara (AAP) za 1. mesec
              </p>
            </div>
          </div>
          <ChevronDown
            className={`w-5 h-5 text-[var(--text-muted)] shrink-0 transition-transform duration-200 ${
              openCards.aap ? "rotate-180" : ""
            }`}
            strokeWidth={1.75}
            aria-hidden="true"
          />
        </button>

        {openCards.aap && (
          <div className="px-5 pb-5 pt-3 space-y-4 text-base leading-relaxed text-[var(--text-muted)] border-t border-[var(--border)]/60">
            <div>
              <h3 className="font-semibold text-[var(--text)] mb-2.5 flex items-center gap-2">
                <Sparkles
                  className="w-4.5 h-4.5 text-[var(--sage)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                Tri jednostavna pravila bezbednog sna
              </h3>
              <ul className="space-y-2.5">
                <li className="flex items-start gap-2.5">
                  <CheckCircle2
                    className="w-5 h-5 text-[var(--sage)] shrink-0 mt-0.5"
                    strokeWidth={2}
                    aria-hidden="true"
                  />
                  <span>
                    <strong className="text-[var(--text)]">
                      Sam u svom prostoru:
                    </strong>{" "}
                    u krevecu ili kolevci u istoj sobi sa tobom, bez jastuka,
                    ogradica, ćebadi i plišanih igračaka.
                  </span>
                </li>
                <li className="flex items-start gap-2.5">
                  <CheckCircle2
                    className="w-5 h-5 text-[var(--sage)] shrink-0 mt-0.5"
                    strokeWidth={2}
                    aria-hidden="true"
                  />
                  <span>
                    <strong className="text-[var(--text)]">
                      Uvek na leđima:
                    </strong>{" "}
                    za svako noćno spavanje i svaku dnevnu dremku.
                  </span>
                </li>
                <li className="flex items-start gap-2.5">
                  <CheckCircle2
                    className="w-5 h-5 text-[var(--sage)] shrink-0 mt-0.5"
                    strokeWidth={2}
                    aria-hidden="true"
                  />
                  <span>
                    <strong className="text-[var(--text)]">
                      Čvrsta, ravna podloga:
                    </strong>{" "}
                    ravan dušek sa zategnutim čaršavom i prijatna sobna
                    temperatura (oko 20–22 °C) u vreći za spavanje.
                  </span>
                </li>
              </ul>
            </div>

            <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-2.5">
              <h3 className="font-semibold text-[var(--text)] flex items-center gap-2">
                <Stethoscope
                  className="w-5 h-5 text-[var(--terracotta)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                Kada se mirno javiti pedijatru
              </h3>
              <p className="text-base text-[var(--text-muted)]">
                U prvim mesecima nikada nije suvišno pitati pedijatra za savet.
                Pozovi lekara odmah ako primetiš bilo šta od sledećeg:
              </p>
              <ul className="space-y-2 text-base text-[var(--text)] list-disc pl-5">
                <li>
                  Rektalna temperatura od <strong>38,0 °C ili viša</strong> (kod
                  beba mlađih od 3 meseca svaka povišena temperatura traži
                  pregled lekara).
                </li>
                <li>
                  <strong>Manje od 4 mokre pelene</strong> u toku 24 sata (nakon
                  prve nedelje života).
                </li>
                <li>
                  Izražena pospanost ili malaksalost — beba se neuobičajeno
                  teško budi za obrok ili deluje mlitavo.
                </li>
                <li>
                  Odbijanje više uzastopnih obroka, učestalo povraćanje u mlazu
                  ili otežano, ubrzano disanje uz uvlačenje rebara.
                </li>
              </ul>
            </div>

            <p className="text-sm leading-relaxed text-[var(--text-muted)] pt-1">
              Napomena: Mali Ritam je informativni i umirujući dnevnik za
              roditelje i ne predstavlja medicinski uređaj niti zamenu za savet
              pedijatra.
            </p>
          </div>
        )}
      </article>
    </div>
  );
}
