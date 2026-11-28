const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: 375, height: 815 }, deviceScaleFactor: 1.6 });
  const base = 'file://' + path.resolve(process.argv[2] || 'app.html');
  const out = process.argv[3] || 'out';
  const shots = ['hero-day-quicklog','hero-night-timer','feature-1-quicklog-day','feature-2-ritam-day','feature-3-private-day'];
  for (const lang of ['sr','en']) for (const s of shots) {
    await pg.goto(`${base}?shot=${s}&lang=${lang}`); await pg.waitForTimeout(300);
    await pg.screenshot({ path: `${out}/${s}-${lang}.png` });
  }
  for (const tt of (process.argv[4]||'').split(',').filter(Boolean)) {
    await pg.goto(`${base}?t=${tt}&lang=sr`); await pg.waitForTimeout(300);
    await pg.screenshot({ path: `${out}/t${tt}.png` });
  }
  await b.close();
})();
