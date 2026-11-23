export type MicroCelebrationCategory =
  | "sleep_start"
  | "sleep_done"
  | "feed_done"
  | "cluster_feed"
  | "diaper_done"
  | "hydration_milestone"
  | "care_done";

export interface MaternalMicroMessage {
  id: string;
  category: MicroCelebrationCategory;
  title: string;
  body: string;
  source: string;
}

/**
 * 24 tople, kontekstualne poruke podrške i neuronauke za mamu
 * (Netflix dokumentarac „Babies” i pedijatrijske smernice AAP).
 */
export const MATERNAL_MICRO_MESSAGES: MaternalMicroMessage[] = [
  // --- SLEEP STARTED (3) ---
  {
    id: "sleep-start-1",
    category: "sleep_start",
    title: "Mirno je utonuo u san — i ti sad možeš da odahneš",
    body: "U prvim minutima sna bebe često ulaze u aktivan san sa sitnim trzajima. To je zdrav znak da njegov nervni sistem radi punom parom.",
    source: "Dr Mark Blumberg · Univerzitet u Ajovi",
  },
  {
    id: "sleep-start-2",
    category: "sleep_start",
    title: "Bravo mama, uspela si da mu pružiš mir",
    body: "Tvoj glas, miris i toplina su najbrži put do sigurnog sna. Iskoristi ovih nekoliko desetina minuta za gutljaj vode i svoj predah.",
    source: "Mirna nega u 1. mesecu",
  },
  {
    id: "sleep-start-3",
    category: "sleep_start",
    title: "Dok spava, njegov mozak crta mapu tela",
    body: "Ako primetiš sitan osmeh ili trzaj ručice, to su takozvani sonarni signali kojima mozak upoznaje svaki mišić i zglob.",
    source: "Dr Mark Blumberg · dokumentarac „Babies”",
  },

  // --- SLEEP COMPLETED (6) ---
  {
    id: "sleep-done-1",
    category: "sleep_done",
    title: "Još jedna dragocena dremka je sačuvana",
    body: "Tokom ove dremke vretena sna su prebacila tvoj glas, osmeh i miris iz njegovog malog hipokampusa pravo u dugoročno pamćenje.",
    source: "Dr Rebecca Spencer · UMass Amherst",
  },
  {
    id: "sleep-done-2",
    category: "sleep_done",
    title: "Svaki san je gorivo za rast",
    body: "Upravo tokom dubokog sna telo luči najviše hormona rasta. Čak i kraća dremka od 35 minuta potpuno osvežava bebin mozak.",
    source: "Dr Michelle Lampl · Univerzitet Emori",
  },
  {
    id: "sleep-done-3",
    category: "sleep_done",
    title: "Odmoran je i spreman za novu pažnju",
    body: "U prvom mesecu kratki ciklusi spavanja su biološki plan — njegov hipotalamus tek gradi most za budući noćni ritam.",
    source: "Dr André Fenton · Univerzitet u Njujorku",
  },
  {
    id: "sleep-done-4",
    category: "sleep_done",
    title: "Odličan ritam za bebu od mesec dana",
    body: "Bebin hipokampus se brzo napuni novim utiscima, pa mu svako dremanje otvara nov prostor za učenje sveta oko sebe.",
    source: "Dr Rebecca Spencer · dokumentarac „Babies”",
  },
  {
    id: "sleep-done-5",
    category: "sleep_done",
    title: "Mirni snovi grade jake sinapse",
    body: "Svaki put kada ga pustiš da spava u svom ritmu, pomažeš mozgu da poveže milione novih nervnih veza.",
    source: "Neuronauka ranog razvoja",
  },
  {
    id: "sleep-done-6",
    category: "sleep_done",
    title: "Sve ide baš kako treba",
    body: "Bez obzira da li je spavao u krevecu, na tvojim grudima ili u kolicima — dobio je kvalitetan odmor koji mu je trebao.",
    source: "Podrška za mirne dane",
  },

  // --- FEEDING COMPLETED (5) ---
  {
    id: "feed-done-1",
    category: "feed_done",
    title: "Sit, topao i zadovoljan",
    body: "U prvom mesecu bebin želudac je još mali, a mozak raste munjevito — zato su česti obroci najlepši znak zdravog apetita.",
    source: "Pedijatrijske smernice AAP",
  },
  {
    id: "feed-done-2",
    category: "feed_done",
    title: "Bravo mama — svaki obrok je i doza bliskosti",
    body: "Dok jede u tvom naručju, kod oboje se oslobađa oksitocin koji umiruje otkucaje srca i gradi osećaj potpune sigurnosti.",
    source: "Biologija privrženosti",
  },
  {
    id: "feed-done-3",
    category: "feed_done",
    title: "Gorivo za njegov mozak koji ne staje",
    body: "Mleko u prvim nedeljama obezbeđuje zdrave masti neophodne za oblaganje nervnih vlakana i brz razvoj vida i sluha.",
    source: "Nauka ranog razvoja",
  },
  {
    id: "feed-done-4",
    category: "feed_done",
    title: "Lepo ste usklađeni",
    body: "Hranjenje na njegov zahtev u prvom mesecu pomaže mu da sam prepozna osećaj sitosti i raste tačno u svom tempu.",
    source: "Američka akademija pedijatara (AAP)",
  },
  {
    id: "feed-done-5",
    category: "feed_done",
    title: "Divno napreduje, obrok po obrok",
    body: "Ne zaboravi ni na sebe mama — čaša vode i mali zalogaj posle hranjenja su tvoji najbolji saveznici.",
    source: "Briga za mamu",
  },

  // --- CLUSTER FEEDING (3) ---
  {
    id: "cluster-1",
    category: "cluster_feed",
    title: "Češći obroci znače da upravo raste",
    body: "Istraživanja dr Michelle Lampl pokazuju da bebe rastu u naglim skokovima. Češće traženje mleka je prirodan signal za novi skok u rastu.",
    source: "Dr Michelle Lampl · Univerzitet Emori",
  },
  {
    id: "cluster-2",
    category: "cluster_feed",
    title: "Klaster hranjenje je faza, ne znak da mleka nedostaje",
    body: "Večernja potreba da češće jede potpuno je normalna oko prve četiri nedelje — tako traži i dodatnu energiju i tvoj umirujući zagrljaj.",
    source: "Pedijatrijske smernice AAP",
  },
  {
    id: "cluster-3",
    category: "cluster_feed",
    title: "Na pravom ste putu tokom skoka u rastu",
    body: "Posle dana sa češćim hranjenjem bebe često odspavaju malo duže jer telo koristi tu energiju za rast kostiju i mozga.",
    source: "Dr Michelle Lampl · dokumentarac „Babies”",
  },

  // --- DIAPER COMPLETED (4) ---
  {
    id: "diaper-1",
    category: "diaper_done",
    title: "Pelena zabeležena — još jedan miran znak",
    body: "Svaka mokra pelena je najjednostavnija i najpouzdanija potvrda da tvoj dečak dobija dovoljno tečnosti i mleka.",
    source: "Smernice AAP za 1. mesec",
  },
  {
    id: "diaper-2",
    category: "diaper_done",
    title: "Stomačić i varenje lepo rade svoj posao",
    body: "U prvom mesecu pelene govore više od svake vage — miran si pokazatelj da ishrana teče odlično.",
    source: "Pedijatrijska nega",
  },
  {
    id: "diaper-3",
    category: "diaper_done",
    title: "Čist, suv i spreman za maženje",
    body: "Kratki razgovori i osmeh dok mu menjaš pelenu za njega su najlepša mala vežba jezika i prepoznavanja tvog lica.",
    source: "Rani razvoj govora",
  },
  {
    id: "diaper-4",
    category: "diaper_done",
    title: "Sve je uredno i na svom mestu",
    body: "Redovne mokre i mekane ukakane pelene potvrđuju da je unos mleka u poslednja 24 sata sasvim dovoljan.",
    source: "Smernice AAP",
  },

  // --- HYDRATION MILESTONE (5-6+ WET DIAPERS) (2) ---
  {
    id: "hydration-1",
    category: "hydration_milestone",
    title: "Hidratacija je zvanično na vrhuncu",
    body: "Dostigli ste 5+ mokrih pelena u poslednja 24 sata — to je zlatni pedijatrijski dokaz da tvoj dečak dobija sasvim dovoljno mleka.",
    source: "Američka akademija pedijatara (AAP)",
  },
  {
    id: "hydration-2",
    category: "hydration_milestone",
    title: "Bravo mama — mleka i hidratacije ima napretek",
    body: "Krug hidratacije je pun. Možeš biti potpuno mirna: tvoj dečak je dobro nahranjen i lepo napreduje.",
    source: "Smernice AAP za novorođenče",
  },

  // --- DAILY CARE (TUMMY TIME) (2) ---
  {
    id: "care-1",
    category: "care_done",
    title: "Mala vežba, velika snaga za vrat i leđa",
    body: "Samo nekoliko minuta na stomaku dnevno jača mišiće vrata, ramena i trupa i pomaže mu da uskoro stabilno drži glavu.",
    source: "Smernice za motorički razvoj",
  },
  {
    id: "care-3",
    category: "care_done",
    title: "Divna mala navika za danas",
    body: "Svaka kratka igra na stomaku uz tvoj glas i osmeh pomaže njegovom motoričkom razvoju u mirnom tempu.",
    source: "Mali Ritam",
  },
];

const lastPickedByCat: Partial<Record<MicroCelebrationCategory, string>> = {};

export function pickMaternalMicroMessage(
  category: MicroCelebrationCategory
): MaternalMicroMessage {
  const pool = MATERNAL_MICRO_MESSAGES.filter((m) => m.category === category);
  if (pool.length === 0) return MATERNAL_MICRO_MESSAGES[0];
  const lastId = lastPickedByCat[category];
  const filtered = pool.length > 1 ? pool.filter((m) => m.id !== lastId) : pool;
  const chosen = filtered[Math.floor(Math.random() * filtered.length)];
  lastPickedByCat[category] = chosen.id;
  return chosen;
}

export function triggerGentleHaptic(): void {
  if (typeof navigator !== "undefined" && "vibrate" in navigator) {
    try {
      navigator.vibrate(12);
    } catch {
      // Ignoriši ako pregledač ne dozvoljava vibraciju
    }
  }
}
