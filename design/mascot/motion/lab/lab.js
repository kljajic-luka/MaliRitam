'use strict';
{
const $ = (s, r = document) => r.querySelector(s);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const store = { get(k, d) { try { const v = localStorage.getItem('hhlab.' + k); return v === null ? d : JSON.parse(v); } catch { return d; } },
  set(k, v) { try { localStorage.setItem('hhlab.' + k, JSON.stringify(v)); } catch { /* private mode */ } } };

const BREATH = 'breath b(t): inhale 38% (cos ease), exhale to 85%, rest; T ±8%, amp ±12% per breath (seeded); sigh ×1.6 amp ×1.3 T every 6–9 breaths';
const WARP = 'one stitchable distortionEffect on the composed rig (VARIANTS §0.3), maxSampleOffset 0.03·size; TimelineView ≤ 30 Hz';
const CARDS = {
  A: [
    { code: 'A1', name: 'Soft breath', chip: 'In-app', look: 'Only breath, blinks and ears. The quietest.',
      recipe: `${BREATH}\nT 3.6 s day / 4.7 s night\nchest 0.010 · swell 0.014 · spine 0.006 · lag 0.08 s\nblinks half→closed→half, step 0.06 s (night 0.08), gaps 4–9 s (night 6–11)\nears 4°·sin(2πu)(1−u), 0.28 s, 2nd ear +0.08 s, stillness 6–14 s\n${WARP}` },
    { code: 'A2', name: 'Living weight', chip: 'In-app', look: 'Slow weight shifts and one small behaviour every 8–20 s.', more: true,
      recipe: `A1 +\nweight shift φ = 0.9°·(0.6 sin(2πt/11+a) + 0.4 sin(2πt/17+b)) about (0.60, floor)\nbehaviour bag every 8–20 s (no repeat until empty): ear flick 5°/0.32 s · slow blink (step ×2) · head tilt θ→2.5° 0.6 s ease-out, hold 1.2 s, back 0.8 s · sigh\ntilt follow-through spring ω 9, ζ 0.75 → ears −1.4·(θL−θ), spines rotate 0.6·(θL−θ)` },
    { code: 'A3', name: 'Curious companion', chip: 'In-app', look: 'Sniffs, looks up, perks ears every 6–14 s. Most alive; may feel busy.', more: true,
      recipe: `A2 + bag every 6–14 s adds: nose sniff (3 × 0.12 s pulses) · look up θ→−2° 1.4 s · both-ear perk +5° 0.5 s · shoulder lift chest +0.012 over 0.9 s\nnight: no sniff, gaps ×1.6` },
  ],
  B: [
    { code: 'B1', name: 'Deep slow', chip: 'In-app', look: 'Just a deep, slow breath and the shadow.',
      recipe: `${BREATH} (inhale 45%)\nT 5.6 s day / 7.3 s night\nchest 0.016 · swell 0.022 (ball centre 0.52,0.55, radius 0.40) · spine 0.008 · lag 0.12 s\n${WARP}` },
    { code: 'B2', name: 'Dreaming', chip: 'In-app', look: 'Sighs, a nose twitch every 18–35 s, a tiny re-curl every 1–2 min.', rare: true,
      recipe: `B1 + sigh every 5–8 breaths\nnose twitch: 2 pulses 0.12 s, every 18–35 s (local warp at 0.735, 0.57)\nre-curl every 60–120 s: sx 1.015 · sy 0.985 · φ 0.8°, 1.0 s in, 0.8 s out, spring follow-through` },
    { code: 'B3', name: 'Rocked by breath', chip: 'In-app', look: 'The ball rocks gently with each breath; dream dots at night.',
      recipe: `B1 with T 6.2 s\nφ = 0.5°·(b − 0.5)\ndrift dots (today's look): 3 dots 0.032/0.044/0.056·size, opacity 0.22, night only` },
  ],
  C: [
    { code: 'C1', name: 'Soft settle', chip: 'Widget-feasible', look: 'The new picture fades in and settles from 96%.',
      recipe: `Image(state.still).id(state)\n.transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)))\n.animation(.smooth(duration: 0.6), value: state)\nText: .contentTransition(.opacity)` },
    { code: 'C2', name: 'Dream blur', chip: 'Widget-feasible', look: 'A soft blur dissolve, like waking up.',
      recipe: `Image(state.still).id(state)\n.transition(.blurReplace)\n.animation(.smooth(duration: 0.7), value: state)` },
    { code: 'C3', name: 'Sink and rise', chip: 'Widget-feasible', look: 'The old picture sinks a little, the new one rises into place.',
      recipe: `.transition(.asymmetric(\n  insertion: .offset(y: 0.05·h).combined(with: .opacity),\n  removal: .offset(y: 0.03·h).combined(with: .opacity)))\n.animation(.spring(duration: 0.8, bounce: 0), value: state)` },
  ],
  Dsave: [
    { code: 'D1', name: 'Warm nod', chip: 'In-app', look: 'A small tilt toward you, a slow blink, warm cheeks.', play: 'D1',
      recipe: `1.6 s · θ 0→2.5° (0–0.35 s ease-out), hold, →0 (1.2–1.6 s)\nslow blink at 0.40 s (step ×2) · blush 0.5·sin(π t/1.6)\nnight: 1.2°, no blush · no haptic (logCommit already fired) · burst gate 60 s` },
    { code: 'D2', name: 'Deep breath', chip: 'In-app', look: 'One bigger, deeper breath with happy eyes.', play: 'D2',
      recipe: `1.5 s · chest +0.022: in 0–0.6 s, hold to 1.1 s, out to 1.5 s\nhappy eyes 0.55–1.1 s · spine ripple on the exhale 0.004·sin(6πu)e^(−4u)\nnight: +0.012, half eyes` },
    { code: 'D3', name: 'Ear perk', chip: 'In-app', look: 'Both ears perk up, happy eyes, a tiny lift.', play: 'D3',
      recipe: `1.2 s · ears +6° (0–0.25 s ease-out, right ear +0.08 s), back by 1.2 s\nhappy eyes 0.2–0.7 s · sy 1.012 (0.1–0.45 s), no overshoot\nnight: ears +3°, no happy eyes` },
  ],
  Dhug: [
    { code: 'H1', name: 'Heart hold', chip: 'In-app', look: 'The hedgehog holds a small heart for a moment.', play: 'H1', placeholder: 'N2',
      recipe: `2.1 s · crossfade R1 → pose_heart 0.25 s, breathe 1.6 s, crossfade back 0.25 s\nlater: Veo clip K4 (R1 → heart, 12 fps), then this still\nno haptic (Zajedno D19)` },
    { code: 'H2', name: 'Self-hug', chip: 'In-app', look: 'A gentle squeeze, happy eyes, a little heart rises.', play: 'H2', placeholder: 'N2',
      recipe: `2.0 s · sx 0.975 sy 1.015 about (0.60, floor): in 0–0.4 s, hold, release 1.5–2.0 s\nhappy eyes 0.1–1.6 s · blush 0.7 · heart rises 0.10 and fades 0.3–1.5 s\nnight: half eyes, blush 0.35` },
    { code: 'H3', name: 'Quiet glow', chip: 'In-app', look: 'No heart: a slow blink, a tilt and warm cheeks.', play: 'H3',
      recipe: `1.8 s · slow blink at 0.3 s · blush 0.6 · θ 1.5° toward you\nnight: blush 0.3` },
  ],
  Dtouch: [
    { code: 'T1', name: 'Look up + wiggle', chip: 'In-app', look: 'Looks up at you, happy eyes, a small happy wiggle.', play: 'T1', touch: true,
      recipe: `1.1 s · θ → −2° (0–0.25 s), back by 0.9 s · happy eyes 0.1–0.7 s\nφ keys: 0 → +1.5° (0.35) → −1.0° (0.55) → +0.5° (0.75) → 0 (0.95), ease-in-out\nhaptic: hedgehogPurr once at touch-down · night: slow blink + breath T×1.4 for 6 s` },
    { code: 'T2', name: 'Lean in', chip: 'In-app', look: 'Leans toward your finger, ears perk, happy eyes.', play: 'T2', touch: true,
      recipe: `0.9 s · φ ±1.5° toward the tap side (0–0.3 s), back by 0.9 s · ears +4° · happy eyes 0.1–0.6 s\nhaptic: hedgehogPurr once · night as T1` },
    { code: 'T3', name: 'Purr shiver', chip: 'In-app', look: 'Happy eyes and a tiny spine ripple in time with the purr.', play: 'T3', touch: true,
      recipe: `0.7 s · happy eyes 0–0.6 s · spine += 0.004·sin(2π·6t)·e^(−6t)\nhaptic: hedgehogPurr once · night as T1` },
  ],
  E: [
    { code: 'E1', name: 'Grounded', chip: 'In-app · shadow also in widgets', look: 'Just the soft breathing shadow.', depth: { shadowOn: true, earsOn: false, spineOn: false },
      recipe: `Ellipse at (0.56, floor−0.004), radii (w, 0.034), RadialGradient #3A2A22 α₀ → clear\nscaleX 1 − 0.5·chest·b · opacity α₀(1 − 0.12 b) · night α₀ ×1.875` },
    { code: 'E2', name: 'Layered', chip: 'In-app', look: 'Shadow + ears that trail the head and ride the breath.', depth: { shadowOn: true, earsOn: true, spineOn: false },
      recipe: `E1 + ears: rotate −1.4·(θL − θ) about their pivots, lift 0.006·bL` },
    { code: 'E3', name: 'Full body', chip: 'In-app', look: 'Shadow + ear depth + spines that swell and settle late.', depth: { shadowOn: true, earsOn: true, spineOn: true },
      recipe: `E2 + spine ring: smoothstep(0.20, 0.44, |uv − C|), radial swell spine·b(t − lag), tilt follow-through 0.6·(θL − θ)` },
  ],
};
const GROUPS = ['A', 'B', 'C', 'Dsave', 'Dhug', 'Dtouch', 'E'];

const S = { night: false, dim: false, rm: matchMedia('(prefers-reduced-motion: reduce)').matches, big: false,
  picks: store.get('picks', {}), sl: Object.assign({ shadowA: 0.16, shadowW: 0.30, swell: 0.014, spine: 0.006, lag: 0.08 }, store.get('sliders', {})) };
const t0 = performance.now();
const now = () => (performance.now() - t0) / 1000;
const dpr = Math.min(3, window.devicePixelRatio || 1);
const px = (css) => Math.min(400, Math.round(css * dpr));
// Cards without their own depth flags follow the E pick (FD #28 picked E2: spines move only in reactions).
const pickedDepth = () => (CARDS.E.find((c) => c.code === (S.picks.E || 'E3')) || CARDS.E[2]).depth;
const depth = (flags) => ({ ...pickedDepth(), ...flags, shadowA: S.sl.shadowA, shadowW: S.sl.shadowW, swell: S.sl.swell, spine: S.sl.spine, lag: S.sl.lag });

// ---------- living tiles
const tiles = [];
let entry = 0;
const widgets = [];
let seed = 11;
function makeTile(canvases, code, opts = {}) {
  const life = new M.Life(code, seed += 7);
  const tile = { canvases, life, code, opts, visible: true, rmReact: null };
  tiles.push(tile);
  const io = new IntersectionObserver((es) => { tile.visible = es.some((e) => e.isIntersecting); });
  canvases.forEach((c) => io.observe(c));
  return tile;
}
function baseCode(group) { const a = S.picks.A; return group.startsWith('D') ? (a || 'A2') : null; }
function renderTile(tile, t) {
  const sleep = tile.life.v.kind === 'sleep';
  let p;
  if (S.rm) {
    p = { kind: sleep ? 'sleep' : 'awake', b: 0, bL: 0, chest: 0, swell: 0, spine: 0, theta: 0, dTheta: 0, phi: 0, nose: 0, sx: 1, sy: 1, eyes: null, earL: 0, earR: 0, earLift: 0, blush: 0, heartPose: 0, heartRise: -1 };
    if (tile.rmReact && t - tile.rmReact < 2) p.heartPose = M.env(t - tile.rmReact, 0, 0.16, 1.84, 2.0);
  } else p = tile.life.frame(t, S.night, depth(tile.opts.depth));
  const art = sleep ? 'sleep' : S.rm ? 'idle' : 'rig';
  for (const cv of tile.canvases) R.draw({ canvas: cv, p, art, night: S.night, rm: S.rm, depth: depth(tile.opts.depth), t });
}
function trigger(tile, name, ctx = {}) {
  const t = now();
  if (S.rm) { if (name === 'H1' || name === 'H2') tile.rmReact = t; return; }
  const isTouch = name.startsWith('T');
  tile.life.trigger(S.night && isTouch ? 'TN' : name, t, ctx);
}

// ---------- cards
function cardHTML(c, group) {
  const views = group === 'C'
    ? `<div class="widgets" data-w="${c.code}"></div>`
    : `<div class="view"><figure><canvas class="big" width="${px(200)}" height="${px(200)}" aria-label="${esc(c.name)}, 200 pt preview"></canvas><figcaption>200 pt</figcaption></figure>
       <figure><canvas class="hero" width="${px(92)}" height="${px(92)}" aria-hidden="true"></canvas><figcaption>Home 92 pt</figcaption></figure></div>`;
  const extra = [c.play && !c.touch ? `<button type="button" data-play="${c.play}">Play</button>` : '',
    c.touch ? '<span class="pill">Tap the hedgehog · purrs once</span>' : '',
    c.more ? '<button type="button" data-more>Next behaviour now</button>' : '',
    c.rare ? '<button type="button" data-rare>Show a rare moment</button>' : '',
    c.placeholder ? `<span class="placeholder">Heart is a placeholder: art pending (${c.placeholder})</span>` : ''].join('');
  return `<article class="card" data-code="${c.code}" data-group="${group}">
    <div class="card-head"><span class="code">${c.code}</span><span class="name">${esc(c.name)}</span><span class="chip">${esc(c.chip)}</span></div>
    <p class="look">${esc(c.look)}</p>${views}${extra ? `<div class="row">${extra}</div>` : ''}
    <details><summary>SwiftUI recipe</summary><pre>${esc(c.recipe)}</pre></details>
    <button type="button" class="pick">Pick ${c.code}</button></article>`;
}
for (const g of GROUPS) {
  const host = $(`.cards[data-group="${g}"]`);
  host.innerHTML = CARDS[g].map((c) => cardHTML(c, g)).join('');
  for (const c of CARDS[g]) {
    const el = host.querySelector(`[data-code="${c.code}"]`);
    if (g === 'C') { buildWidgets(el.querySelector('.widgets'), c.code); continue; }
    const cvs = [...el.querySelectorAll('canvas')];
    const life = g === 'A' || g === 'B' ? c.code : g === 'E' ? 'A2' : 'A2';
    const tile = makeTile(cvs, life, { depth: c.depth, group: g });
    tile.base = g.startsWith('D');
    el.querySelector('[data-play]')?.addEventListener('click', () => trigger(tile, c.play));
    el.querySelector('[data-more]')?.addEventListener('click', () => tile.life.nextBehaviour(now()));
    el.querySelector('[data-rare]')?.addEventListener('click', () => { tile.life.trigger('NOSE2', now(), {}); setTimeout(() => tile.life.trigger('RECURL', now(), {}), 700); });
    if (c.touch) cvs.forEach((cv) => cv.addEventListener('pointerdown', (e) => {
      const r = cv.getBoundingClientRect(); trigger(tile, c.play, { side: e.clientX < r.left + r.width * 0.6 ? -1 : 1 }); }));
  }
}
// D cards follow the A pick (default A2)
function rebaseD() { const code = S.picks.A || 'A2'; for (const t of tiles) if (t.base && t.code !== code) { t.code = code; t.life = new M.Life(code, seed += 7); } }

// ---------- picks
function pickLine() {
  const order = GROUPS.map((g) => S.picks[g]).filter(Boolean);
  if (S.picks.E) { const s = S.sl; order.push(`s${s.shadowA.toFixed(2)} w${s.shadowW.toFixed(2)} b${s.swell.toFixed(3)} sp${s.spine.toFixed(3)} l${s.lag.toFixed(2)}`); }
  return order.join(' ');
}
function syncPicks() {
  document.querySelectorAll('.card').forEach((el) => {
    const on = S.picks[el.dataset.group] === el.dataset.code; el.classList.toggle('picked', on);
    el.querySelector('.pick').textContent = on ? `Picked ${el.dataset.code}` : `Pick ${el.dataset.code}`; });
  $('#pickCount').textContent = GROUPS.filter((g) => S.picks[g]).length;
  $('#pickLine').textContent = pickLine() || 'Nothing picked yet.';
  const miss = GROUPS.filter((g) => !S.picks[g]).map((g) => ({ A: 'A awake', B: 'B sleeping', C: 'C widgets', Dsave: 'after saving', Dhug: 'hug', Dtouch: 'touch', E: 'E depth' }[g]));
  $('#pickMissing').textContent = miss.length ? `Still to pick: ${miss.join(', ')}.` : 'All seven picked. Thank you!';
  store.set('picks', S.picks);
}
document.addEventListener('click', (e) => {
  const b = e.target.closest('.pick'); if (!b) return;
  const card = b.closest('.card'); S.picks[card.dataset.group] = card.dataset.code;
  if (card.dataset.group === 'A') rebaseD();
  syncPicks();
});
$('#picksBtn').addEventListener('click', () => { syncPicks(); $('#sheet').hidden = false; $('#copyPicks').focus(); });
$('#closeSheet').addEventListener('click', () => { $('#sheet').hidden = true; });
$('#sheet').addEventListener('click', (e) => { if (e.target.id === 'sheet') $('#sheet').hidden = true; });
$('#clearPicks').addEventListener('click', () => { S.picks = {}; syncPicks(); });
$('#copyPicks').addEventListener('click', async () => {
  try { await navigator.clipboard.writeText(pickLine()); $('#copyMsg').textContent = 'Copied. Paste it into the chat.'; }
  catch { $('#copyMsg').textContent = 'Copy is blocked here: press and hold the line above to select it.'; }
});

// ---------- sliders (E)
const SL = [['shadowA', 'Shadow opacity', 0, 0.4, 0.01], ['shadowW', 'Shadow width', 0.15, 0.45, 0.01], ['swell', 'Belly swell', 0, 0.03, 0.001], ['spine', 'Spine amount', 0, 0.015, 0.0005], ['lag', 'Spine lag (s)', 0, 0.2, 0.01]];
$('#sliders').innerHTML = SL.map(([k, label, a, b, st]) => `<label>${label}<output id="o_${k}"></output><input type="range" id="s_${k}" min="${a}" max="${b}" step="${st}" value="${S.sl[k]}"></label>`).join('')
  + '<div class="row"><button type="button" id="resetSl" class="quiet">Reset depth</button></div>';
const showSl = () => SL.forEach(([k]) => { $(`#o_${k}`).textContent = S.sl[k]; $(`#s_${k}`).value = S.sl[k]; });
SL.forEach(([k]) => $(`#s_${k}`).addEventListener('input', (e) => { S.sl[k] = +e.target.value; store.set('sliders', S.sl); showSl(); syncPicks(); }));
$('#resetSl').addEventListener('click', () => { Object.assign(S.sl, { shadowA: 0.16, shadowW: 0.30, swell: 0.014, spine: 0.006, lag: 0.08 }); store.set('sliders', S.sl); showSl(); syncPicks(); });
showSl();

// ---------- widgets (C): still → still, one system transition per entry
const STATES = [
  ['Awake', 'idle', null, 'Last feed 02:14', 'Poslednje hranjenje u 02:14'],
  ['Sleep started', 'sleep', null, 'Sleeping · 0 min', 'Spava · 0 min'],
  ['Woke up', 'rig', 'half', 'Sleep ended 04:05', 'Spavanje završeno u 04:05'],
  ['Feed in progress', 'cuddle', null, 'Feeding · 12 min', 'Hranjenje traje · 12 min'],
  ['Feed ended', 'rig', 'half', 'Last feed 04:31', 'Poslednje hranjenje u 04:31'],
  ['Hug received', 'heart', null, 'Saša sent you a hug · 04:50', 'Saša ti šalje zagrljaj · 04:50'],
  ['Morning (07–10)', 'pose_wave', null, 'Last feed 07:05', 'Poslednje hranjenje u 07:05'],
  ['Evening (18–21)', 'pose_reader', null, 'Last feed 19:40', 'Poslednje hranjenje u 19:40'],
  ['Night (21–07)', 'sleep', null, 'Last feed 22:10', 'Poslednje hranjenje u 22:10'],
];
function buildWidgets(host, code) {
  host.innerHTML = `<div class="wsmall"><div class="mascot" data-m="s"></div><div class="wline"></div></div>
    <div class="wlock"><div class="mascot" data-m="l"></div><div class="wline"></div></div>
    <p class="placeholder" hidden>Placeholder: art pending (N1 blanket / N2 heart)</p>`;
  widgets.push({ host, code });
}
function mascotSize(kind) { if (S.big) return 64; const st = STATES[entry]; return kind === 's' ? (st[1] === 'sleep' && st[0] === 'Sleep started' ? 24 : 32) : 40; }
function stillCanvas(state, size) {
  const cv = document.createElement('canvas'); cv.width = cv.height = px(size); R.still(cv, state[1], S.night, state[2]); return cv;
}
function setWidget(w, animate) {
  const st = STATES[entry];
  for (const m of w.host.querySelectorAll('.mascot')) {
    const size = mascotSize(m.dataset.m); m.style.width = m.style.height = size + 'px';
    const old = m.querySelector('canvas'); const cv = stillCanvas(st, size); m.appendChild(cv);
    if (old && animate) {
      const T = S.rm ? { d: 160, out: [{ opacity: 1 }, { opacity: 0 }], in: [{ opacity: 0 }, { opacity: 1 }], e: 'linear' }
        : w.code === 'C1' ? { d: 600, out: [{ opacity: 1, transform: 'scale(1)' }, { opacity: 0, transform: 'scale(0.96)' }], in: [{ opacity: 0, transform: 'scale(0.96)' }, { opacity: 1, transform: 'scale(1)' }], e: 'cubic-bezier(.3,0,.2,1)' }
        : w.code === 'C2' ? { d: 700, out: [{ opacity: 1, filter: 'blur(0px)' }, { opacity: 0, filter: 'blur(8px)' }], in: [{ opacity: 0, filter: 'blur(8px)' }, { opacity: 1, filter: 'blur(0px)' }], e: 'cubic-bezier(.3,0,.2,1)' }
        : { d: 800, out: [{ opacity: 1, transform: 'translateY(0)' }, { opacity: 0, transform: 'translateY(3%)' }], in: [{ opacity: 0, transform: 'translateY(5%)' }, { opacity: 1, transform: 'translateY(0)' }], e: 'cubic-bezier(.2,.8,.2,1)' };
      old.animate(T.out, { duration: T.d, easing: T.e, fill: 'forwards' }).onfinish = () => old.remove();
      cv.animate(T.in, { duration: T.d, easing: T.e });
    } else if (old) old.remove();
  }
  for (const line of w.host.querySelectorAll('.wline')) {
    const old = line.querySelector('span'); const sp = document.createElement('span');
    sp.innerHTML = `${esc(st[3])}<small lang="sr-Latn">${esc(st[4])}</small>`; line.appendChild(sp);
    if (old && animate) { old.animate([{ opacity: 1 }, { opacity: 0 }], { duration: S.rm ? 160 : 300, fill: 'forwards' }).onfinish = () => old.remove();
      sp.animate([{ opacity: 0 }, { opacity: 1 }], { duration: S.rm ? 160 : 300 }); } else if (old) old.remove();
  }
  w.host.querySelector('.placeholder').hidden = !['cuddle', 'heart'].includes(st[1]);
}
function refreshWidgets(animate) { $('#entryLabel').textContent = `Entry ${entry + 1}/${STATES.length}: ${STATES[entry][0]}`; widgets.forEach((w) => setWidget(w, animate)); }
$('#nextEntry').addEventListener('click', () => { entry = (entry + 1) % STATES.length; refreshWidgets(true); });
$('#tBig').addEventListener('change', (e) => { S.big = e.target.checked; refreshWidgets(false); });

// ---------- intro hero + reference clips
const heroTile = makeTile([$('#heroBig')], 'A2', {});
const clipCv = $('#clipCv'); clipCv.width = clipCv.height = px(160);
const MATCH = { curlEnd: { s: 1.1993, a: [0.5222, 0.9333], o: [-0.0236, 0.0333] }, wakeStart: { s: 1.195, a: [0.5222, 0.9361], o: [-0.0236, 0.0306] } };
let clip = null, clipRest = 'idle';
async function playClip(kind) {
  const tod = S.night && kind === 'curl' ? 'night' : 'day';
  if (kind === 'wake' && S.night) { clip = { xfade: true, t0: now(), from: 'sleep', to: 'idle' }; clipRest = 'idle'; return; }
  const n = kind === 'curl' ? 37 : 30, names = Array.from({ length: n }, (_, i) => `clip_${kind}_${tod}_${String(i).padStart(2, '0')}`);
  await R.preload(names);
  clip = { kind, frames: names.map((x) => R.ready[x]), t0: now() }; clipRest = kind === 'curl' ? 'sleep' : 'idle';
}
function drawClip(t) {
  const ctx = clipCv.getContext('2d'), N = clipCv.width;
  const stillDraw = (art, a = 1) => { const c = document.createElement('canvas'); c.width = c.height = N; R.still(c, art, S.night, null); ctx.globalAlpha = a; ctx.drawImage(c, 0, 0); ctx.globalAlpha = 1; };
  ctx.clearRect(0, 0, N, N);
  if (!clip) { stillDraw(clipRest); return; }
  const u = t - clip.t0;
  if (clip.xfade) { const k = Math.min(1, u / 0.16); stillDraw(clip.from, 1 - k); stillDraw(clip.to, k); if (k >= 1) clip = null; return; }
  const dur = clip.frames.length / 12, i = Math.min(clip.frames.length - 1, Math.floor(u * 12)), im = clip.frames[i];
  const end = clip.kind === 'curl' ? MATCH.curlEnd : null, start = clip.kind === 'wake' ? MATCH.wakeStart : null;
  let k = 0, m = null, still = null, sa = 0;
  if (u < 0.16) { sa = 1 - M.ss(u / 0.16); still = clip.kind === 'curl' ? 'idle' : 'sleep'; if (start) { m = start; k = 1 - M.ss(u / 0.16); } }
  else if (u > dur - 0.16) { sa = M.ss((u - dur + 0.16) / 0.16); still = clip.kind === 'curl' ? 'sleep' : 'idle'; if (end) { m = end; k = sa; } }
  ctx.save();
  if (m) { const s = 1 + (m.s - 1) * k; ctx.translate((m.a[0] + m.o[0] * k) * N, (m.a[1] + m.o[1] * k) * N); ctx.scale(s, s); ctx.translate(-m.a[0] * N, -m.a[1] * N); }
  if (im) { ctx.globalAlpha = 1 - sa; ctx.drawImage(im, 0, 0, N, N); }
  ctx.restore(); ctx.globalAlpha = 1;
  if (still) stillDraw(still, sa);
  if (u > dur) clip = null;
}
$('#playCurl').addEventListener('click', () => playClip('curl'));
$('#playWake').addEventListener('click', () => playClip('wake'));

// ---------- toggles
function applyToggles() {
  document.body.classList.toggle('night', S.night); $('#stage').classList.toggle('dim', S.dim);
  $('#tNight').checked = S.night; $('#tDim').checked = S.dim; $('#tRM').checked = S.rm; refreshWidgets(false);
}
$('#tNight').addEventListener('change', (e) => { S.night = e.target.checked; applyToggles(); });
$('#tDim').addEventListener('change', (e) => { S.dim = e.target.checked; applyToggles(); });
$('#tRM').addEventListener('change', (e) => { S.rm = e.target.checked; applyToggles(); });
const theme = document.documentElement.dataset.theme;
S.night = theme === 'dark' || (theme !== 'light' && matchMedia('(prefers-color-scheme: dark)').matches);

// ---------- loop (≤ 30 fps, visible tiles only, paused when hidden)
let last = 0;
function loop(ms) {
  requestAnimationFrame(loop);
  if (document.hidden || ms - last < 33) return; last = ms;
  const t = now();
  for (const tile of tiles) if (tile.visible) renderTile(tile, t);
  drawClip(t);
}
const ART = ['rig_idle', 'rig_base', 'rig_ear_left', 'rig_ear_right', 'rig_eyes_half', 'rig_eyes_closed', 'rig_eyes_happy', 'rig_sleep', 'pose_reader', 'pose_shelter', 'pose_wave'];
R.preload(ART.flatMap((a) => [`${a}_day`, `${a}_night`])).then(() => {
  rebaseD(); applyToggles(); syncPicks(); requestAnimationFrame(loop);
  if (!R.hasGL) document.querySelector('.intro-text').insertAdjacentHTML('beforeend', '<p class="hint">WebGL is off in this browser, so the body warp is not shown.</p>');
});
}
