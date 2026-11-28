const { chromium } = require('playwright');
const path = require('path'); const fs = require('fs');
(async () => {
  const lang = process.argv[2]; const out = process.argv[3]; fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: 375, height: 815 }, deviceScaleFactor: 1.6 });
  await pg.goto('file://' + path.resolve('app.html') + '?lang=' + lang + '&t=27');
  await pg.waitForTimeout(500);
  await pg.evaluate(() => renderAt(3)); await pg.waitForTimeout(300);
  const FPS = 30, DUR = 30;
  for (let i = 0; i < FPS * DUR; i++) {
    await pg.evaluate(tt => renderAt(tt), i / FPS);
    await pg.screenshot({ path: `${out}/f${String(i).padStart(4, '0')}.png` });
  }
  await pg.evaluate(() => { window.NOCAP = true; renderAt(11.4); }); await pg.waitForTimeout(200);
  await pg.screenshot({ path: `${out}/poster.png` });
  await b.close();
})();
