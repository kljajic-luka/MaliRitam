# R10 Founder iPhone Checklist (Build #1, ≤ 20 min, one thumb, at night)

> **When:** the first night Build #1 is on your iPhone from TestFlight. **Hands:** one thumb, phone in your usual night grip. **Light:** dark room, brightness as you normally keep it at night.
> **Why:** these are the checks a Simulator cannot do (feel, haptics, Lock Screen, widgets, real VoiceOver). Everything else was checked in R10 (see [`../audits/2026-12-01-r10-premium-audit.md`](../audits/2026-12-01-r10-premium-audit.md)).
> **How to record:** for each line write **OK**, **Meh** (works, but feels off) or **No** (broken), plus one short note if it isn't OK. Send the list back in chat or as a [Feedback](../../ios/QA_DEVICE_RUNBOOK.md) note. Screenshots help; never include your baby's name or notes.
> **Spec:** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) §9. Each block names the rubric rows it closes.

## A. Evening setup (≈ 4 min, before bed)

1. **Widgets (rows 11, 12):** long-press the Home Screen → add the Mali Ritam **small** and **medium** widgets. In the app: `Podešavanja` → `Pomoćnici u 3 ujutru (vidžet i Siri)` on.
2. **Tinted (row 11):** long-press the Home Screen → `Edit` → `Customize` → `Tinted`. The hedgehog is a single-colour silhouette, never a white blob. Numbers and labels stay readable. Switch back afterwards.
3. **StandBy (row 11):** charge the phone on its side, locked. The StandBy widget shows large bold numbers and no hedgehog. In a dark room it turns red; the meaning must still be clear without colour.
4. **9-hour sleep Live Activity (rows 11, 6), start:** when the baby falls asleep for the night, tap `Spavanje` on Home. Lock the phone. The Lock Screen shows the small sleeping hedgehog, "Spava od HH:MM" and a ticking timer. Note the start time: ________.

## B. At night, in bed (≈ 8 min, at a real wake-up)

5. **Night look (rows 2, 5):** open the app. The background is near-black green, text is warm grey (not white), nothing glows. No shadows, only thin rims. Nothing is hard to read.
6. **First touch (rows 4, 6):** with one thumb, without shifting your grip, reach `Hranjenje`, `Pelena` and `Završi san` / `Spavanje`. All three pads are within reach above the tab bar.
7. **Haptics on the nightstand (row 7):** phone flat on the nightstand, tap `Hranjenje` → `Zabeleži sada`. You feel **one** soft double-tap, never a buzz that rattles the table. Tap `Poništi` on the Undo pill: one soft, falling tap, and the feed disappears from `Poslednji zapisi`. Nothing makes a sound.
8. **Save speed (row 6):** the entry appears instantly; no animation makes you wait before the save.
9. **Hedgehog at night (row 8):** the hero hedgehog breathes slowly (about one breath every 6 s), no ear twitches. Tap it: breathing slows, no purr buzz at night. It never blocks a pad.
10. **Lock Screen end (row 11):** if the baby wakes, lock the phone, then on the Lock Screen tap `Završi san` on the sleep card. Face ID / passcode is required. The card ends and `Zapisi` shows one sleep with the right length.
11. **Undo pill & tab bar (rows 5, 6):** they float above the content (glass on iOS 26, solid on older iOS). Switching tabs fades; nothing slides sideways.

## C. Morning (≈ 5 min)

12. **9-hour rule (row 11):** if the sleep from step 4 ran past 8 h without you ending it: before 8 h the Lock Screen card changed to the calm final card "Spava od HH:MM · više od 8 h · Tačno vreme vidiš u aplikaciji" with no ticking timer, and `Završi san` still worked. In the app, the duration matches the real start time. (If the baby woke earlier, write "not reached" and repeat on a later night.)
13. **Morning bubble (rows 1, 9):** between 07:00 and 11:00 in Day mode, the butter bubble shows one factual line about last night (wake-ups, longest sleep). No praise, no judgement, no exclamation marks. Hidden while a timer runs.
14. **Day look (rows 2, 5):** cream paper with a faint grain, soft plum shadows (not grey), butter age chip. Try the moon/sun toggle in the header: it switches at once and stays until the next automatic switch.
15. **Ritam (row 10):** open `Ritam` → `Noćas`. Last night's sleep is one continuous arc across midnight. Drag your thumb around the ring: the readout floats above your thumb, and you feel one light tick only when you cross an event.

## D. Accessibility spot-checks (≈ 3 min, any time)

16. **AX5 (rows 3, 12):** `Settings` → `Accessibility` → `Display & Text Size` → `Larger Text` → max. On Home, Nauka (open an article) and Ritam: no clipped Serbian words, pads stack vertically, the hero hides the hedgehog. Then reset text size.
17. **VoiceOver (row 12):** triple-click the side button (set the shortcut in `Accessibility Shortcut` if needed). On Home swipe right: the order is header → hero → Danas → last entries → pads → tab bar. Each pad says its name. Triple-click to turn it off.
18. **Voice Control (row 12):** turn on Voice Control and say "Tap Hranjenje" (and "Tap Završi san" while sleep runs). Turn it off.
19. **Reduce Motion & Smart Invert (rows 6, 8, 12):** with Reduce Motion on, the hedgehog is still and screens crossfade. With Smart Invert on, the hedgehog art is not inverted.
20. **Diagnostics share (S6):** `Podešavanja` → `Pošalji utisak` → turn on `Dodaj tehničku dijagnostiku (zapisi rada i padovi)` → the preview scrolls and the share button opens the share sheet. The preview has no name or notes.

## Result

- **All OK →** tell the agent "R10 device pass OK"; S8 (pilot gate) can start.
- **Any No →** send the list; the agent fixes it in a small follow-up PR before S8.
- **Meh lines →** collected for the 3–5 night log ([`../../ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §6.5), not a blocker.
