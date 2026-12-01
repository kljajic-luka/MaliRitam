# `design/landing-media/` — maliritam.com screenshot & demo-video generator

Builds the four landing-page screenshots (Night timer hero, full-height feed sheet, Ritam Day, `Nauka` Fenton card with verbatim `ScienceCatalog.swift` copy; iOS status bar + Dynamic Island baked in, 750 × 1630) (`site/assets/screens/*-{sr,en}.png`) and the 30-second demo video (`site/assets/demo/demo-{sr,en}.mp4` + `poster-{sr,en}.png`) as **rendered mock-ups**. They are not simulator captures.

- **Evidence used:** the approved Day/Night mockups in `docs/design/assets/2026-11-28/` (Calm UX decisions, `CALM-UX-*`), the `NurseryTheme` Day + Night v3 tokens, the gouache hedgehog 02 mascot, and real `sr-Latn`/`en` strings from `ios/LittleRhythmApp/Design/L10n*.swift`. All data is synthetic (nickname "Sunce", Belgrade 03:17).
- **Video storyboard (30 s, muted, burned-in captions):**
  1. 03:17 Night welcome.
  2. One touch starts the nursing timer.
  3. Fast-forward 12 minutes.
  4. Save with one tap, then the Undo capsule.
  5. Undo; the timer carries on.
  6. Save again.
  7. Ritam: the whole night on one clock, with ring and 7-day strip drawing in.
  8. End card.
- **Replace later:** once a Codemagic `ios-screenshots` `MotionTourUITests` run is available, swap in the real recording and captures under the same file names.

Regenerate from this folder (Linux devbox with Playwright + ffmpeg):

```sh
mkdir -p out && node shoot.js app.html out          # 8 stills -> out/<name>-<lang>.png (750 x 1630)
node video.js sr frames-sr && node video.js en frames-en   # 900 frames + poster each
ffmpeg -framerate 30 -i frames-sr/f%04d.png -c:v libx264 -profile:v high -preset slow -crf 17 \
  -pix_fmt yuv420p -tune animation -movflags +faststart -an ../../site/assets/demo/demo-sr.mp4   # same for en
```

`out/` and `frames-*/` are scratch output. Don't commit them.
