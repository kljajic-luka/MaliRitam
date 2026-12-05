// Living-hedgehog motion model. Every number comes from ../VARIANTS.md; keep them in sync.
// Pure functions + small per-tile state objects; no DOM here.
'use strict';
const M = (() => {
  const FLOOR = 0.9574;
  const ANCHORS = {
    awake: { C: [0.58, 0.55], B: [0.63, 0.70], Br: [0.20, 0.19], H: [0.62, 0.60], P: [0.60, FLOOR], N: [0.735, 0.475] },
    sleep: { C: [0.52, 0.55], B: [0.52, 0.55], Br: [0.40, 0.40], H: [0.62, 0.60], P: [0.52, FLOOR], N: [0.735, 0.57] },
  };
  const EAR_PIVOTS = { left: [0.4706, 0.3443], right: [0.7779, 0.3193] };
  const CHEEKS = [[0.54, 0.47], [0.78, 0.455]];
  const NIGHT = { amp: 0.6, period: 1.3, gaps: 1.6 };

  // Seeded PRNG (the app uses SplitMix64; any seeded generator is equivalent for judging).
  function rng(seed) {
    let a = seed >>> 0;
    return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  }
  const lerp = (a, b, u) => a + (b - a) * u;
  const clamp01 = (x) => Math.max(0, Math.min(1, x));
  const ss = (x) => { x = clamp01(x); return x * x * (3 - 2 * x); };
  const easeOut = (x) => 1 - (1 - clamp01(x)) ** 3;
  const easeInOut = ss;
  // Piecewise keyframes: [[t, v], ...] with ease-in-out between keys.
  function track(keys, t) {
    if (t <= keys[0][0]) return keys[0][1];
    for (let i = 1; i < keys.length; i++) {
      if (t <= keys[i][0]) { const [t0, v0] = keys[i - 1], [t1, v1] = keys[i];
        return lerp(v0, v1, easeInOut((t - t0) / (t1 - t0))); }
    }
    return keys[keys.length - 1][1];
  }
  // up over [a,b], hold, down over [c,d] (0..1 envelope)
  const env = (t, a, b, c, d, upEase = easeInOut) => t < a || t > d ? 0 : t < b ? upEase((t - a) / (b - a)) : t <= c ? 1 : 1 - easeInOut((t - c) / (d - c));

  // §0.2 breath curve
  function breathShape(p, inhale) {
    if (p < inhale) return 0.5 - 0.5 * Math.cos(Math.PI * p / inhale);
    if (p < 0.85) return 0.5 + 0.5 * Math.cos(Math.PI * (p - inhale) / (0.85 - inhale));
    return 0;
  }
  class BreathTrack {
    constructor(seed, T, inhale, sighEvery) {
      this.r = rng(seed); this.T = T; this.inhale = inhale; this.sighEvery = sighEvery;
      this.list = []; this.next = 0; this.untilSigh = this.drawSigh(); this.slowUntil = -1; this.forceSigh = false;
    }
    drawSigh() { const [a, b] = this.sighEvery; return a + Math.floor(this.r() * (b - a + 1)); }
    extend(t, periodMul) {
      while (this.next <= t + 1) {
        let T = this.T * periodMul * (1 + (this.r() * 2 - 1) * 0.08), amp = 1 + (this.r() * 2 - 1) * 0.12;
        if (--this.untilSigh <= 0 || this.forceSigh) { amp *= 1.6; T *= 1.3; this.untilSigh = this.drawSigh(); this.forceSigh = false; }
        if (this.next < this.slowUntil) T *= 1.4;
        this.list.push({ t0: this.next, T, amp }); this.next += T;
        if (this.list.length > 24) this.list.shift();
      }
    }
    at(t) {
      if (t < 0) return 0;
      for (let i = this.list.length - 1; i >= 0; i--) { const br = this.list[i];
        if (t >= br.t0) return t < br.t0 + br.T ? br.amp * breathShape((t - br.t0) / br.T, this.inhale) : 0; }
      return 0;
    }
  }

  // §0.6 blinks
  class Blinks {
    constructor(seed) { this.r = rng(seed); this.nextAt = 1 + this.r() * 3; this.cur = null; }
    update(t, night) {
      if (!this.cur && t >= this.nextAt) {
        const dbl = this.r() < 0.125;
        this.cur = { t0: t, dbl };
        const [a, b] = night ? [6, 11] : [4, 9];
        const gap = this.r() < 0.125 ? 12 + this.r() * 4 : a + this.r() * (b - a);
        this.nextAt = t + gap;
      }
      if (!this.cur) return null;
      const step = night ? 0.08 : 0.06, u = t - this.cur.t0, one = 3 * step;
      let k = u;
      if (this.cur.dbl && u > one + 0.12) k = u - one - 0.12;
      else if (this.cur.dbl && u > one) return null;
      if (k >= one) { if (!this.cur.dbl || u > 2 * one + 0.12) this.cur = null; return null; }
      return ['half', 'closed', 'half'][Math.min(2, Math.floor(k / step))];
    }
  }
  const slowBlink = (u, night) => { const s = (night ? 0.08 : 0.06) * 2; return u < 0 || u >= 3 * s ? null : ['half', 'closed', 'half'][Math.floor(u / s)]; };

  // §0.5 ear twitch: 4°·sin(2πu)(1−u) over 0.28 s, other ear 0.08 s later; stillness 6–14 s
  class Ears {
    constructor(seed) { this.r = rng(seed); this.nextAt = 2 + this.r() * 5; this.t0 = -9; this.both = true; this.first = 'left'; }
    update(t, night) {
      if (night) return { left: 0, right: 0 }; // FD #28 / today's engine: ear twitches are day only
      if (t >= this.nextAt) { this.t0 = t; this.both = this.r() < 0.5; this.first = this.r() < 0.5 ? 'left' : 'right';
        this.nextAt = t + (6 + this.r() * 8) * (night ? NIGHT.gaps : 1); }
      const tw = (u) => u < 0 || u > 1 ? 0 : 4 * Math.sin(2 * Math.PI * u) * (1 - u);
      const a = tw((t - this.t0) / 0.28), b = this.both ? tw((t - this.t0 - 0.08) / 0.28) : 0;
      const amp = night ? NIGHT.amp : 1;
      return this.first === 'left' ? { left: -a * amp, right: b * amp } : { left: -b * amp, right: a * amp };
    }
  }

  // §A idle behaviours (shuffle bag, no repeat until empty)
  const BEHAVIOURS = {
    earFlick: { dur: 0.4, fn: (u, s) => ({ [s.side === 'left' ? 'earL' : 'earR']: (s.side === 'left' ? -1 : 1) * 5 * Math.sin(2 * Math.PI * Math.min(u / 0.32, 1)) * (1 - Math.min(u / 0.32, 1)) }) },
    slowBlink: { dur: 0.72, fn: (u, s, night) => ({ eyes: slowBlink(u, night) }) },
    headTilt: { dur: 2.6, fn: (u) => ({ theta: 2.5 * env(u, 0, 0.6, 1.8, 2.6, easeOut) }) },
    sigh: { dur: 0, fn: () => ({}), start: (st) => { st.breath.forceSigh = true; } },
    sniff: { dur: 0.7, day: true, fn: (u) => { let n = 0; for (const s0 of [0, 0.27, 0.54]) if (u >= s0 && u < s0 + 0.12) n = Math.sin(Math.PI * (u - s0) / 0.12); return { nose: n }; } },
    lookUp: { dur: 1.4, fn: (u) => ({ theta: -2 * env(u, 0, 0.4, 1.0, 1.4, easeOut), eyes: u < 0.15 || u > 1.25 ? 'half' : null }) },
    earPerk: { dur: 0.5, fn: (u) => { const e = env(u, 0, 0.15, 0.3, 0.5); return { earL: -5 * e, earR: 5 * e }; } },
    shoulderLift: { dur: 0.9, fn: (u) => ({ chestAdd: 0.012 * Math.sin(Math.PI * clamp01(u / 0.9)) }) },
  };
  const BAGS = { A2: ['earFlick', 'slowBlink', 'headTilt', 'sigh'], A3: ['earFlick', 'slowBlink', 'headTilt', 'sigh', 'sniff', 'lookUp', 'earPerk', 'shoulderLift'] };
  const GAPS = { A2: [8, 20], A3: [6, 14] };

  // §D reactions: (u, ctx) -> modifiers; ctx = {night, side}
  const REACTIONS = {
    D1: { dur: 1.6, fn: (u, c) => ({ theta: (c.night ? 1.2 : 2.5) * env(u, 0, 0.35, 1.2, 1.6, easeOut), eyes: slowBlink(u - 0.4, c.night), blush: c.night ? 0 : 0.5 * Math.sin(Math.PI * clamp01(u / 1.6)) }) },
    D2: { dur: 1.5, fn: (u, c) => ({ chestAdd: (c.night ? 0.012 : 0.022) * env(u, 0, 0.6, 1.1, 1.5), eyes: u > 0.55 && u < 1.1 ? (c.night ? 'half' : 'happy') : null, spineAdd: u > 1.1 ? 0.004 * Math.sin(2 * Math.PI * 3 * (u - 1.1)) * Math.exp(-4 * (u - 1.1)) : 0 }) },
    D3: { dur: 1.2, fn: (u, c) => { const a = c.night ? 3 : 6; return { earL: -a * env(u, 0, 0.25, 0.7, 1.2, easeOut), earR: a * env(u, 0.08, 0.33, 0.7, 1.2, easeOut), eyes: !c.night && u > 0.2 && u < 0.7 ? 'happy' : null, sy: 1 + 0.012 * env(u, 0.1, 0.45, 0.45, 1.2) }; } },
    H1: { dur: 2.1, fn: (u) => ({ heartPose: env(u, 0, 0.25, 1.85, 2.1) }) },
    H2: { dur: 2.0, fn: (u, c) => { const e = env(u, 0, 0.4, 1.5, 2.0); return { sx: 1 - 0.025 * e, sy: 1 + 0.015 * e, eyes: u > 0.1 && u < 1.6 ? (c.night ? 'half' : 'happy') : null, blush: (c.night ? 0.35 : 0.7) * e, heartRise: u >= 0.3 && u <= 1.5 ? (u - 0.3) / 1.2 : -1 }; } },
    H3: { dur: 1.8, fn: (u, c) => { const e = env(u, 0, 0.5, 1.2, 1.8); return { eyes: slowBlink(u - 0.3, c.night), blush: (c.night ? 0.3 : 0.6) * e, theta: 1.5 * e }; } },
    T1: { dur: 1.1, fn: (u) => ({ theta: -2 * env(u, 0, 0.25, 0.25, 0.9, easeOut), eyes: u > 0.1 && u < 0.7 ? 'happy' : null, phi: track([[0, 0], [0.35, 1.5], [0.55, -1.0], [0.75, 0.5], [0.95, 0]], u) }) },
    T2: { dur: 0.9, fn: (u, c) => { const e = env(u, 0, 0.3, 0.5, 0.9, easeOut); return { phi: 1.5 * c.side * e, earL: -4 * e, earR: 4 * e, eyes: u > 0.1 && u < 0.6 ? 'happy' : null }; } },
    T3: { dur: 0.7, fn: (u) => ({ eyes: u < 0.6 ? 'happy' : null, spineAdd: u < 0.6 ? 0.004 * Math.sin(2 * Math.PI * 6 * u) * Math.exp(-6 * u) : 0 }) },
    TN: { dur: 0.72, fn: (u, c) => ({ eyes: slowBlink(u, true) }) }, // night touch: slow blink + slower breath
    RECURL: { dur: 2.6, fn: (u) => { const e = env(u, 0, 1.0, 1.0, 1.8); return { sx: 1 + 0.015 * e, sy: 1 - 0.015 * e, phi: 0.8 * e }; } },
    NOSE2: { dur: 0.5, fn: (u) => { let n = 0; for (const s0 of [0, 0.25]) if (u >= s0 && u < s0 + 0.12) n = Math.sin(Math.PI * (u - s0) / 0.12); return { nose: n }; } },
  };

  // Variant configs. kind: awake | sleep
  const VARIANTS = {
    A1: { kind: 'awake', T: 3.6, chest: 0.010, swell: 0.014, spine: 0.006, lag: 0.08 },
    A2: { kind: 'awake', T: 3.6, chest: 0.010, swell: 0.014, spine: 0.006, lag: 0.08, sway: true, bag: 'A2' },
    A3: { kind: 'awake', T: 3.6, chest: 0.010, swell: 0.014, spine: 0.006, lag: 0.08, sway: true, bag: 'A3' },
    B1: { kind: 'sleep', T: 5.6, chest: 0.016, swell: 0.022, spine: 0.008, lag: 0.12 },
    B2: { kind: 'sleep', T: 5.6, chest: 0.016, swell: 0.022, spine: 0.008, lag: 0.12, sigh: [5, 8], dream: true },
    B3: { kind: 'sleep', T: 6.2, chest: 0.016, swell: 0.022, spine: 0.008, lag: 0.12, rock: true, dots: true },
  };

  // Per-tile living state.
  class Life {
    constructor(code, seed) {
      this.code = code; this.v = VARIANTS[code]; this.seed = seed; this.reset();
    }
    reset() {
      const v = this.v, s = this.seed;
      this.breath = new BreathTrack(s, v.T, v.kind === 'sleep' ? 0.45 : 0.38, v.sigh || [6, 9]);
      this.blinks = new Blinks(s + 1); this.ears = new Ears(s + 2); this.r = rng(s + 3);
      this.ph = [this.r() * 6.28, this.r() * 6.28];
      this.bag = []; this.beh = null; this.behNext = 3 + this.r() * 4;
      this.dreamNose = 18 + this.r() * 17; this.dreamCurl = 60 + this.r() * 60;
      this.react = null; this.thL = 0; this.thV = 0; this.lastT = 0;
    }
    trigger(name, t, ctx) { this.react = { name, t0: t, ctx }; if (name === 'TN') this.breath.slowUntil = t + 6; }
    nextBehaviour(t) { this.behNext = t; }
    pickBehaviour(night) {
      // FD #28: A3 by day, the calmer A2 set at night (ADR-037 calmer hedgehog at night).
      const bagName = night ? 'A2' : this.v.bag;
      if (this.bagName !== bagName) { this.bag = []; this.bagName = bagName; }
      if (!this.bag.length) { this.bag = BAGS[bagName].slice(); for (let i = this.bag.length - 1; i > 0; i--) { const j = Math.floor(this.r() * (i + 1)); [this.bag[i], this.bag[j]] = [this.bag[j], this.bag[i]]; } }
      let name = this.bag.pop();
      if (night && BEHAVIOURS[name].day) name = 'slowBlink';
      return name;
    }
    // Returns render params for time t (seconds). depth = {shadow, ears, spine} flags + slider values.
    frame(t, night, depth) {
      const v = this.v, nA = night ? NIGHT.amp : 1, nP = night ? NIGHT.period : 1;
      this.breath.extend(t, nP);
      const lag = depth.lag ?? v.lag;
      const b = this.breath.at(t), bL = this.breath.at(t - lag);
      const k = v.kind === 'sleep' ? 1 : 0;
      const swellBase = k ? v.swell * (depth.swell / 0.014) : depth.swell;
      const spineBase = k ? v.spine * (depth.spine / 0.006) : depth.spine;
      const p = { kind: v.kind, b, bL, chest: v.chest * nA * b, swell: swellBase * nA * b,
        spine: depth.spineOn ? spineBase * nA * bL : 0, theta: 0, phi: 0, nose: 0, sx: 1, sy: 1,
        eyes: null, earL: 0, earR: 0, blush: 0, heartPose: 0, heartRise: -1, dots: false };
      if (v.kind === 'awake') {
        p.eyes = this.blinks.update(t, night);
        const e = this.ears.update(t, night); p.earL = e.left; p.earR = e.right;
        if (v.sway) { const T1 = 11 * nP, T2 = 17 * nP;
          p.phi = 0.9 * nA * (0.6 * Math.sin(2 * Math.PI * t / T1 + this.ph[0]) + 0.4 * Math.sin(2 * Math.PI * t / T2 + this.ph[1])); }
        if (v.bag) {
          if (!this.beh && t >= this.behNext) {
            const name = this.pickBehaviour(night), B = BEHAVIOURS[name];
            this.beh = { name, t0: t, side: this.r() < 0.5 ? 'left' : 'right' };
            if (B.start) B.start(this);
            const [a, g] = GAPS[night ? 'A2' : v.bag]; this.behNext = t + B.dur + (a + this.r() * (g - a)) * (night ? NIGHT.gaps : 1);
          }
          if (this.beh) { const B = BEHAVIOURS[this.beh.name], u = t - this.beh.t0;
            if (u > B.dur) this.beh = null; else apply(p, B.fn(u, this.beh, night), nA); }
        }
      } else {
        if (v.rock) p.phi = 0.5 * nA * (b - 0.5);
        if (v.dots) p.dots = night;
        if (v.dream) {
          if (t >= this.dreamNose) { this.trigger('NOSE2', t, {}); this.dreamNose = t + 18 + this.r() * 17; }
          if (t >= this.dreamCurl) { this.trigger('RECURL', t, {}); this.dreamCurl = t + 60 + this.r() * 60; }
        }
      }
      if (this.react) { const R = REACTIONS[this.react.name], u = t - this.react.t0;
        if (u > R.dur) this.react = null; else apply(p, R.fn(u, { night, side: 1, ...this.react.ctx }), 1); }
      // tilt follow-through spring (ω 9, ζ 0.75)
      const dt = Math.min(0.05, Math.max(0, t - this.lastT)); this.lastT = t;
      const w = 9, z = 0.75; for (let i = 0; i < 4; i++) { const h = dt / 4; const a = w * w * (p.theta - this.thL) - 2 * z * w * this.thV; this.thV += a * h; this.thL += this.thV * h; }
      p.dTheta = this.thL - p.theta;
      if (depth.earsOn) { p.earL += -p.dTheta * 1.4; p.earR += -p.dTheta * 1.4; p.earLift = 0.006 * bL * nA; } else p.earLift = 0;
      return p;
    }
  }
  function apply(p, m, nA) {
    for (const [key, val] of Object.entries(m)) {
      if (val === null || val === undefined) continue;
      if (key === 'eyes') p.eyes = val;
      else if (key === 'chestAdd') p.chest += val;
      else if (key === 'spineAdd') p.spine += val;
      else if (key === 'sx' || key === 'sy') p[key] *= val;
      else if (key === 'heartRise') p.heartRise = val;
      else if (key === 'theta' || key === 'phi' || key === 'earL' || key === 'earR') p[key] += val * nA;
      else p[key] = Math.max(p[key] || 0, val);
    }
  }
  return { FLOOR, ANCHORS, EAR_PIVOTS, CHEEKS, VARIANTS, REACTIONS, Life, env, track, ss, easeOut, rng };
})();
