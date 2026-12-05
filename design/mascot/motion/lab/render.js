// Renderer: compose rig layers (2D) -> one shared WebGL warp (VARIANTS.md §0.3) -> tile canvas,
// with the contact shadow (§0.4) under the body and code-drawn extras (blush, dots, placeholders).
'use strict';
const R = (() => {
  const IMG = {};
  const load = (name) => IMG[name] || (IMG[name] = new Promise((res) => {
    const im = new Image(); im.onload = () => res(im); im.onerror = () => res(null); im.src = `assets/${name}.webp`;
  }));
  const ready = {};
  async function preload(names) { await Promise.all(names.map(async (n) => { ready[n] = await load(n); })); }

  const comp = document.createElement('canvas');
  const cctx = comp.getContext('2d');
  const gl_c = document.createElement('canvas');
  const gl = gl_c.getContext('webgl', { premultipliedAlpha: true, preserveDrawingBuffer: true, alpha: true, antialias: false });

  const VS = `attribute vec2 a;varying vec2 uv;void main(){uv=vec2(a.x*.5+.5,.5-a.y*.5);gl_Position=vec4(a,0.,1.);}`;
  const FS = `precision highp float;varying vec2 uv;uniform sampler2D tex;
uniform vec2 C,B,Br,H,P,N;uniform float floorY,chest,swell,spine,theta,dTheta,phi,nose,sx,sy;
vec2 rot(vec2 v,float a){float c=cos(a),s=sin(a);return vec2(c*v.x-s*v.y,s*v.x+c*v.y);}
void main(){
 float hW=clamp((floorY-uv.y)/.62,0.,1.);
 float hdW=1.-smoothstep(.30,.66,uv.y);
 vec2 src=uv;
 src.y=uv.y+(floorY-uv.y)*chest;
 src.x=C.x+(uv.x-C.x)*(1.+.35*chest*hW);
 vec2 d=(uv-B)/Br;float w=exp(-2.*dot(d,d))*(1.-smoothstep(floorY-.14,floorY-.02,uv.y));
 src-=(uv-B)*swell*w;
 src=H+rot(src-H,-theta*hdW);
 src=P+rot(src-P,-phi*hW);
 float r=length(uv-C);float sW=smoothstep(.20,.44,r);
 src-=(uv-C)*spine*sW;
 src=C+rot(src-C,-dTheta*sW*.6);
 float nW=exp(-pow(length(uv-N)/.035,2.));src.y+=.010*nose*nW;
 src.x=P.x+(src.x-P.x)/sx;src.y=floorY-(floorY-src.y)/sy;
 if(src.x<0.||src.y<0.||src.x>1.||src.y>1.){gl_FragColor=vec4(0.);return;}
 gl_FragColor=texture2D(tex,src);}`;
  let prog = null, U = {}, tex = null;
  if (gl) {
    const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.warn(gl.getShaderInfoLog(s)); return s; };
    prog = gl.createProgram(); gl.attachShader(prog, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, FS));
    gl.linkProgram(prog); gl.useProgram(prog);
    const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    const loc = gl.getAttribLocation(prog, 'a'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
    for (const n of ['C', 'B', 'Br', 'H', 'P', 'N', 'floorY', 'chest', 'swell', 'spine', 'theta', 'dTheta', 'phi', 'nose', 'sx', 'sy']) U[n] = gl.getUniformLocation(prog, n);
    tex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, tex);
    for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
  }
  const DEG = Math.PI / 180;

  // Night grade for code-drawn colours (approximates the pipeline's night_grade).
  const night = (hex, on) => { if (!on) return hex; const n = parseInt(hex.slice(1), 16);
    const c = [(n >> 16) & 255, (n >> 8) & 255, n & 255].map((v, i) => Math.round(v * [0.66, 0.6, 0.53][i]));
    return `rgb(${c.join(',')})`; };

  function heart(ctx, x, y, s, isNight, alpha = 1) {
    ctx.save(); ctx.globalAlpha *= alpha; ctx.translate(x, y); ctx.scale(s, s);
    ctx.beginPath(); ctx.moveTo(0, 0.32); ctx.bezierCurveTo(-0.55, -0.05, -0.42, -0.55, 0, -0.25);
    ctx.bezierCurveTo(0.42, -0.55, 0.55, -0.05, 0, 0.32); ctx.closePath();
    const g = ctx.createRadialGradient(-0.12, -0.2, 0.02, 0, 0, 0.5); g.addColorStop(0, night('#DB927A', isNight)); g.addColorStop(1, night('#C9785A', isNight));
    ctx.fillStyle = g; ctx.fill(); ctx.lineWidth = 0.06; ctx.strokeStyle = night('#4A403C', isNight); ctx.stroke(); ctx.restore();
  }
  function blanket(ctx, N, isNight) {
    ctx.save(); ctx.translate(0.62 * N, 0.76 * N); ctx.rotate(-0.12);
    ctx.beginPath(); ctx.ellipse(0, 0, 0.21 * N, 0.12 * N, 0, 0, Math.PI * 2);
    const g = ctx.createLinearGradient(0, -0.12 * N, 0, 0.12 * N); g.addColorStop(0, night('#F4E4C8', isNight)); g.addColorStop(1, night('#E9C3A6', isNight));
    ctx.fillStyle = g; ctx.fill(); ctx.lineWidth = 0.012 * N; ctx.strokeStyle = night('#4A403C', isNight); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(-0.12 * N, -0.02 * N); ctx.quadraticCurveTo(0, 0.04 * N, 0.13 * N, -0.03 * N);
    ctx.lineWidth = 0.006 * N; ctx.strokeStyle = night('#C9A487', isNight); ctx.stroke(); ctx.restore();
  }
  function blush(ctx, N, amt, isNight) {
    if (amt <= 0.001) return;
    for (const [x, y] of M.CHEEKS) { ctx.save(); ctx.translate(x * N, y * N); ctx.scale(1, 0.045 / 0.08);
      const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 0.092 * N); g.addColorStop(0, night('#E8957E', isNight)); g.addColorStop(1, 'rgba(232,149,126,0)');
      ctx.globalAlpha = amt; ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, 0.092 * N, 0, Math.PI * 2); ctx.fill(); ctx.restore(); }
  }

  // Compose the unwarped body for params p into `comp` at N px.
  function compose(N, p, art, isNight) {
    if (comp.width !== N) { comp.width = N; comp.height = N; }
    cctx.clearRect(0, 0, N, N);
    const tod = isNight ? 'night' : 'day', img = (n) => ready[`${n}_${tod}`];
    if (art.startsWith('pose_') || art === 'cuddle' || art === 'sleep' || art === 'idle') {
      const name = art === 'cuddle' ? 'pose_shelter' : art === 'sleep' ? 'rig_sleep' : art === 'idle' ? 'rig_idle' : art;
      const im = img(name); if (im) cctx.drawImage(im, 0, 0, N, N);
      if (art === 'cuddle') blanket(cctx, N, isNight);
      return;
    }
    // living rig: base → ear_left → ear_right → eye patch → blush (+ heart placeholder)
    const base = img('rig_base'); if (base) cctx.drawImage(base, 0, 0, N, N);
    for (const side of ['left', 'right']) {
      const im = img(`rig_ear_${side}`); if (!im) continue; const [px, py] = M.EAR_PIVOTS[side];
      const ang = side === 'left' ? p.earL : p.earR;
      cctx.save(); cctx.translate(px * N, (py - (p.earLift || 0)) * N); cctx.rotate(ang * DEG); cctx.translate(-px * N, -py * N);
      cctx.drawImage(im, 0, 0, N, N); cctx.restore();
    }
    const eyes = art === 'heart' ? 'happy' : p.eyes;
    if (eyes) { const im = img(`rig_eyes_${eyes}`); if (im) cctx.drawImage(im, 0, 0, N, N); }
    blush(cctx, N, art === 'heart' ? Math.max(p.blush, 0.45) : p.blush, isNight);
    if (art === 'heart') heart(cctx, 0.62 * N, 0.66 * N, 0.13 * N, isNight);
  }

  function warp(N, p) {
    if (gl_c.width !== N) { gl_c.width = N; gl_c.height = N; }
    gl.viewport(0, 0, N, N); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
    gl.bindTexture(gl.TEXTURE_2D, tex); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, comp);
    const A = M.ANCHORS[p.kind === 'sleep' ? 'sleep' : 'awake'];
    for (const k of ['C', 'B', 'Br', 'H', 'P', 'N']) gl.uniform2f(U[k], A[k][0], A[k][1]);
    gl.uniform1f(U.floorY, M.FLOOR); gl.uniform1f(U.chest, p.chest); gl.uniform1f(U.swell, p.swell); gl.uniform1f(U.spine, p.spine);
    gl.uniform1f(U.theta, p.theta * DEG); gl.uniform1f(U.dTheta, p.dTheta * DEG); gl.uniform1f(U.phi, p.phi * DEG);
    gl.uniform1f(U.nose, p.nose); gl.uniform1f(U.sx, p.sx); gl.uniform1f(U.sy, p.sy);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    return gl_c;
  }

  // §0.4 contact shadow
  function shadow(ctx, N, p, isNight, d) {
    if (!d.shadowOn) return;
    const sleep = p.kind === 'sleep', cx = (sleep ? 0.52 : 0.56) * N + 0.04 * Math.sin((p.phi || 0) * DEG) * N, cy = (M.FLOOR - 0.004) * N;
    const rx = (sleep ? 0.40 * d.shadowW / 0.30 : d.shadowW) * N * (1 - 0.5 * p.chest), ry = (sleep ? 0.040 : 0.034) * N;
    const a0 = isNight ? d.shadowA * 1.875 : d.shadowA, a = a0 * (1 - 0.12 * (p.b || 0));
    ctx.save(); ctx.translate(cx, cy); ctx.scale(rx / ry, 1);
    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, ry); g.addColorStop(0, `rgba(58,42,34,${a})`); g.addColorStop(1, 'rgba(58,42,34,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, ry, 0, Math.PI * 2); ctx.fill(); ctx.restore();
  }
  function dots(ctx, N, t) {
    const sizes = [0.032, 0.044, 0.056];
    sizes.forEach((s, i) => { const ph = 0.5 - 0.5 * Math.cos(2 * Math.PI * ((t / 6 + i / 3) % 1));
      const x = (0.74 + 0.07 * i + 0.02 * ph) * N, y = (0.30 - 0.08 * i - 0.04 * ph) * N, r = Math.max(3, s * N) / 2;
      ctx.fillStyle = 'rgba(237,230,220,0.22)'; ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill(); });
  }

  // Draw one tile. o = {canvas, p, art, night, rm, depth, t, extra: {alpha, art2}}
  function draw(o) {
    const cv = o.canvas, ctx = cv.getContext('2d'), N = cv.width;
    ctx.clearRect(0, 0, N, N);
    const p = o.p;
    shadow(ctx, N, o.rm ? { ...p, b: 0, chest: 0, phi: 0 } : p, o.night, o.depth);
    const layer = (art, alpha) => {
      if (alpha <= 0.001) return;
      compose(N, p, art, o.night);
      const still = o.rm || !gl;
      const src = still ? comp : warp(N, art === 'sleep' && p.kind !== 'sleep' ? { ...p, kind: 'sleep' } : p);
      ctx.save(); ctx.globalAlpha = alpha; ctx.drawImage(src, 0, 0, N, N); ctx.restore();
    };
    const hp = p.heartPose || 0;
    layer(o.art, 1 - hp);
    if (hp > 0) layer('heart', hp);
    if (p.heartRise >= 0 && !o.rm) { const u = p.heartRise, a = Math.min(1, u * 5) * (1 - M.ss((u - 0.6) / 0.4));
      heart(ctx, 0.62 * N, (0.68 - 0.10 * u) * N, 0.085 * N, o.night, a); }
    if (p.dots && !o.rm) dots(ctx, N, o.t);
  }
  // Static still (widgets, Reduce Motion): compose without warp onto a canvas.
  function still(cv, art, isNight, eyes) {
    const ctx = cv.getContext('2d'), N = cv.width; ctx.clearRect(0, 0, N, N);
    const p = { earL: 0, earR: 0, earLift: 0, eyes: eyes || null, blush: 0 };
    compose(N, p, art, isNight); ctx.drawImage(comp, 0, 0, N, N);
  }
  return { preload, draw, still, hasGL: !!gl, ready };
})();
