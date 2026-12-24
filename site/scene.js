// The two living pictures: the chase at the top and the dawn at the bottom. Drawn in whole pixels, three to a screen pixel, like the game.
(() => {
  const P = {k:"#1a1030",n:"#2e1f52",v:"#4f3a86",V:"#7d5cc0",l:"#b598ee",w:"#8e2f5c",r:"#d9476a",o:"#f4805c",a:"#ffb056",y:"#ffdc7c",c:"#fff4d6",m:"#1f4a50",q:"#74e4e0",i:"#dcfcf4"};
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches, S = 3;
  const sheet = new Image(); sheet.src = "img/sprites.png";
  const TAU = Math.PI * 2, rnd = (a, b) => a + Math.random() * (b - a), pick = a => a[Math.random() * a.length | 0];
  const FLASH = 296;  // the white copies sit this far down the sheet

  function sprite(g, name, frame, x, y, flip, white) {
    const f = ART[name], [sx, sy, w, h] = f[Math.floor(frame) % f.length];
    x = Math.round(x - w / 2); y = Math.round(y - h);
    const from = sy + (white ? FLASH : 0);
    if (!flip) return g.drawImage(sheet, sx, from, w, h, x, y, w, h);
    g.save(); g.translate(x + w, y); g.scale(-1, 1); g.drawImage(sheet, sx, from, w, h, 0, 0, w, h); g.restore();
  }
  function oval(g, x, y, rx, ry, colour, H) {  // row by row, so the edge stays on the grid
    g.fillStyle = colour;
    for (let r = Math.max(0, Math.ceil(y - ry)); r < Math.min(H, y + ry); r++) {
      const half = Math.round(rx * Math.sqrt(Math.max(0, 1 - ((r - y) / ry) ** 2)));
      if (half) g.fillRect(Math.round(x - half), r, half * 2, 1);
    }
  }
  function sun(g, x, y, r, H, behind) {
    oval(g, x, y, r, r, P.a, H); oval(g, x, y + 2, r - 1, r - 1, P.a, H);
    g.save(); g.beginPath(); g.rect(0, Math.round(y - r * .55), 9999, 9999); g.clip(); oval(g, x, y, r, r, P.y, H); g.restore();
    g.save(); g.beginPath(); g.rect(0, 0, 9999, Math.round(y - r * .55)); g.clip(); oval(g, x, y, r, r, P.c, H); g.restore();
    for (let i = 0; i < 6; i++) { const at = Math.round(y - r * .1 + i * r * .17); g.save(); g.beginPath(); g.rect(0, at, 9999, 1 + (i >> 1)); g.clip(); oval(g, x, y, r, r, behind, H); g.restore(); }
  }
  // The setting sun, carved. Same face as the icon, in units of its own size. It looks at your pointer.
  function carve(g, pts, colour, H) {
    const ys = pts.map(p => p[1]); g.fillStyle = colour;
    for (let r = Math.max(0, Math.ceil(Math.min(...ys))); r < Math.min(H, Math.max(...ys)); r++) {
      const at = []; pts.forEach(([ax, ay], i) => { const [bx, by] = pts[(i + 1) % pts.length]; if (ay > r !== by > r) at.push(ax + (r - ay) / (by - ay) * (bx - ax)); });
      at.sort((a, b) => a - b); for (let i = 0; i + 1 < at.length; i += 2) g.fillRect(Math.round(at[i]), r, Math.max(1, Math.round(at[i + 1]) - Math.round(at[i])), 1);
    }
  }
  const EYE = [[-.8, -.45], [-.6, -.5], [-.16, 0], [-.2, .2], [-.55, .2], [-.76, -.05]], MOUTH = [[-.84, .3], [-.56, .55], [-.4, .45], [-.28, .65], [-.08, .55], [.08, .55], [.28, .65], [.4, .45], [.56, .55], [.84, .3], [.72, .7], [.48, .88], [.36, .74], [.2, .98], [-.2, .98], [-.36, .74], [-.48, .88], [-.72, .7]];
  function lantern(g, x, y, r, H, look, blink) {
    const w = r * 1.22, to = ([a, b]) => [x + a * w, y + b * r];
    carve(g, [[-.12, -1.42], [.2, -1.5], [.28, -1.36], [.12, -1.28], [.16, -.9], [-.16, -.9]].map(to), "#2f7f5c", H);
    oval(g, x, y, w, r, P.a, H);
    for (const [from, c] of [[-1, P.c], [-.72, P.y], [.1, P.a]]) { g.save(); g.beginPath(); g.rect(0, Math.round(y + from * r), 9999, Math.ceil((from < -.8 ? .28 : from < 0 ? .82 : 1) * r)); g.clip(); oval(g, x, y, w, r, c, H); g.restore(); }
    g.fillStyle = P.o; for (const k of [-.64, -.22, .22, .64]) for (let i = Math.ceil(-r); i < r; i++) g.fillRect(Math.round(x + k * w * Math.sqrt(Math.max(0, 1 - (i / r) ** 2))), Math.round(y + i), Math.max(1, Math.round(r * .035)), 1);
    const flip = p => p.map(([a, b]) => [-a, b]);
    for (const p of [EYE, flip(EYE), [[-.07, .24], [.07, .24], [.12, .4], [-.12, .4]], MOUTH]) carve(g, p.map(to), P.k, H);
    if (!blink) for (const side of [-1, 1]) { const e = Math.max(2, Math.round(r * .14)); g.fillStyle = P.c; g.fillRect(Math.round(x + side * w * .44 + look[0] * r * .11 - e / 2), Math.round(y - r * .06 + look[1] * r * .09 - e / 2), e, e); }
  }
  const lift = (x, seed) => Math.sin(x * .021 + seed) * 5 + Math.sin(x * .053 + seed * 2.1) * 2;
  function hill(g, W, H, base, slide, colour, seed) {
    g.fillStyle = colour;
    for (let x = 0; x < W; x++) { const y = Math.round(base - lift(x + slide, seed)); g.fillRect(x, y, 1, H - y); }
  }
  // Things standing on the hills. Each is drawn from its foot.
  const PROPS = {
    grave(g, x, y) { g.fillRect(x - 4, y - 8, 9, 9); g.fillRect(x - 3, y - 9, 7, 1); },
    cross(g, x, y) { g.fillRect(x - 1, y - 11, 3, 12); g.fillRect(x - 4, y - 8, 9, 3); },
    fence(g, x, y) { for (const a of [-8, 0, 8]) g.fillRect(x + a, y - 7, 2, 8); g.fillRect(x - 10, y - 5, 22, 1); g.fillRect(x - 10, y - 3, 22, 1); },
    tree(g, x, y, n) {
      const limb = (a, b, ang, len, w) => { for (let i = 0; i < len; i++) g.fillRect(Math.round(a + Math.cos(ang) * i), Math.round(b + Math.sin(ang) * i), w, w); if (len > 5) for (const t of [-.6, .55]) limb(a + Math.cos(ang) * len, b + Math.sin(ang) * len, ang + t + Math.sin(n + len) * .16, len * .66, Math.max(1, w - 1)); };
      limb(x, y + 2, -Math.PI / 2, 19, 4);
    },
    tower(g, x, y) { g.fillRect(x - 5, y - 46, 11, 48); g.fillRect(x - 3, y - 51, 7, 5); g.fillRect(x - 1, y - 58, 3, 8); g.fillRect(x - 19, y - 30, 9, 32); g.fillRect(x - 11, y - 22, 7, 24); g.fillStyle = P.y; g.fillRect(x, y - 41, 2, 4); },
    fruit(g, x, y) { g.fillRect(x - 2, y - 14, 4, 16); for (const [a, b, r] of [[-7, -18, 7], [7, -18, 7], [0, -24, 9]]) for (let i = -r; i <= r; i++) { const h = Math.round(Math.sqrt(r * r - i * i)); g.fillRect(x + a - h, y + b + i, h * 2, 1); } },
  };
  function row(g, W, base, slide, seed, gap, kinds, colour) {
    for (let n = Math.floor((slide - 40) / gap); n * gap < slide + W + 40; n++) {
      const h = Math.abs(Math.sin(n * 91.7 + seed * 13) * 43758) % 1, x = Math.round(n * gap + h * gap * .6);
      g.fillStyle = colour; PROPS[kinds[Math.floor(h * 997) % kinds.length]](g, Math.round(x - slide), Math.round(base - lift(x, seed)), n);
    }
  }

  function stage(box, make) {  // sizes itself, sleeps off screen, one still picture if motion is unwelcome
    const c = box.querySelector("canvas"), g = c.getContext("2d");
    let on = false, last = 0, raf = 0; const at = {x: -99, y: -99, in: false};
    const scene = make(at);
    const fit = () => { const w = Math.ceil(box.clientWidth / S), h = Math.ceil(box.clientHeight / S); if (c.width !== w || c.height !== h) { c.width = w; c.height = h; c.style.width = w * S + "px"; c.style.height = h * S + "px"; } g.imageSmoothingEnabled = false; };
    const loop = now => { raf = on ? requestAnimationFrame(loop) : 0; const dt = (now - last) / 1000; if (dt < .03) return; last = now; fit(); scene(g, c.width, c.height, Math.min(dt, .1)); };
    const go = () => { if (still) { fit(); for (let i = 0; i < 120; i++) scene(g, c.width, c.height, .05); addEventListener("resize", () => { fit(); scene(g, c.width, c.height, 0); }); return; }
      new IntersectionObserver(e => { on = e[0].isIntersecting; cancelAnimationFrame(raf); if (on) { last = performance.now(); raf = requestAnimationFrame(loop); } }).observe(box); };
    sheet.complete ? go() : sheet.addEventListener("load", go, {once: true});
    addEventListener("pointermove", e => { if (!on) return; const b = box.getBoundingClientRect(); at.x = (e.clientX - b.left) / S; at.y = (e.clientY - b.top) / S; at.in = at.y > 0 && e.clientY < b.bottom; }, {passive: true});
  }

  // --- The chase. Your pointer is a lamp: hold it over them and they burn.
  const HEROES = ["mage", "knight", "witch", "ranger", "monk"], CROWD = ["ghoul", "bones", "ghoul", "brute", "croaker", "mudling", "windfall", "bushel", "rootling"], AIR = ["bat", "wasp", "bat"];
  const tally = document.getElementById("tally");
  const hero = document.querySelector(".hero");
  if (hero) stage(hero, lamp => {
    let t = 0, slide = 0, next = 0, turn = 0, eyes = [0, 0], burned = 0, foes = [], bits = [], shots = [], cool = 0;
    const burst = f => { f.dead = true; for (let i = 0; i < 7; i++) bits.push({x: f.x, y: f.y - 7, a: i / 7 * TAU, v: rnd(16, 38), t: 0, c: pick([P.y, P.a, P.o])}); bits.push({x: f.x, y: f.y, t: 0, puff: true}, {x: f.x, y: f.y, t: 0, gem: true}); };
    return (g, W, H, dt) => {
      t += dt; slide += 17 * dt;
      const ground = Math.round(H * .84), hx = Math.round(W * (W < 280 ? .72 : .8)), wide = W > 280, R = wide ? Math.min(W * .17, H * .27) : Math.min(W * .28, H * .12), sx = wide ? W * .7 : W / 2, sy = H * (wide ? .4 : .585) + Math.sin(t * .4) * 2;
      const want = lamp.in ? [(lamp.x - sx) / W * 2.4, (lamp.y - sy) / H * 2.4] : [Math.sin(t * .5) * .8, .5]; eyes = eyes.map((v, i) => v + (Math.max(-1, Math.min(1, want[i])) - v) * Math.min(1, dt * 6));
      g.fillStyle = P.n; g.fillRect(0, 0, W, H);
      [[P.v, 5.4], [P.w, 4], [P.r, 2.95], [P.o, 2.05], [P.a, 1.38]].forEach(([c, k], i) => oval(g, sx, sy, R * k * (1 + Math.sin(t * .5 - i * .7) * .012) * 1.25, R * k * .82, c, H));
      lantern(g, sx, sy, R, H, eyes, t % 5.3 < .12);
      hill(g, W, H, H * .69, slide * .16, P.w, 1); row(g, W, H * .69, slide * .16, 1, 330, ["tower", "tree"], P.w);
      hill(g, W, H, H * .77, slide * .42, P.v, 3); row(g, W, H * .77, slide * .42, 3, 92, ["tree", "fruit", "tree", "fence"], P.v);
      hill(g, W, H, ground - 6, slide, P.n, 5); row(g, W, ground - 6, slide, 5, 71, ["grave", "cross", "fence", "grave"], P.n);
      const floor = x => ground + 3 - lift(x + slide, 5) * .4;
      if (dt && (next -= dt) < 0 && foes.length < 34) { next = rnd(.16, .5); const air = Math.random() < .28; foes.push({n: pick(air ? AIR : CROWD), x: -16, d: rnd(0, 13), air, s: rnd(9, 15), hold: 0, p: Math.random() * 9}); }
      // the lamp
      if (lamp.in) { g.globalAlpha = .16; oval(g, lamp.x, lamp.y, 19, 19, P.y, H); g.globalAlpha = .22; oval(g, lamp.x, lamp.y, 11, 11, P.c, H); g.globalAlpha = 1; }
      hill(g, W, H, ground + 17, slide * 1.25, P.k, 8);
      foes.sort((a, b) => a.d - b.d);
      for (const f of foes) {
        const stop = hx - 34 - f.d * 2 - (f.p * 7), pace = f.x < stop ? f.s : Math.sin(t + f.p) * 3; f.x += pace * dt;
        f.y = f.air ? ground - 40 - f.d * 4 + Math.sin(t * 3 + f.p) * 6 : floor(f.x) + f.d;
        const near = lamp.in && Math.hypot(lamp.x - f.x, lamp.y - f.y + 8) < 20; f.hold = near ? f.hold + dt : 0; f.hit = Math.max(0, (f.hit || 0) - dt);
        sprite(g, f.n, t * (f.air ? 9 : 5) + f.p, f.x, f.y, false, f.hit > 0 || near && Math.sin(t * 40) > 0);
        if (f.hold > .22 || f.hp <= 0) { burst(f); if (near) { burned++; if (tally) tally.textContent = burned + (burned === 1 ? " kill" : " kills"); } }
      }
      foes = foes.filter(f => !f.dead);
      // whoever is on watch, and the bolts they throw behind them
      turn = Math.floor(t / 7) % HEROES.length; const hy = floor(hx) + 8;
      if (dt && (cool -= dt) < 0 && foes.length) { cool = .55; const f = foes.reduce((a, b) => b.x > a.x ? b : a); if (f.x > 0) shots.push({x: hx - 6, y: hy - 11, f}); }
      for (const s of shots) { const tx = s.f.x, ty = s.f.y - 8, d = Math.hypot(tx - s.x, ty - s.y) || 1, go = 150 * dt; s.x += (tx - s.x) / d * go; s.y += (ty - s.y) / d * go; g.fillStyle = P.y; g.fillRect(Math.round(s.x) - 2, Math.round(s.y) - 1, 5, 3); g.fillStyle = P.c; g.fillRect(Math.round(s.x) - 1, Math.round(s.y), 3, 1); if (d < 7) { s.end = true; s.f.hit = .09; s.f.hp = (s.f.hp ?? 2) - 1; } }
      shots = shots.filter(s => !s.end && !s.f.dead);
      sprite(g, HEROES[turn], [1, 0, 2, 0][Math.floor(t * 7) % 4], hx, hy, false, t % 7 < .12 && t > 7);
      for (const b of bits) { b.t += dt; if (b.puff) sprite(g, "puff", Math.min(3, b.t * 11), b.x, b.y); else if (b.gem) { b.x += (hx - b.x) * Math.min(1, dt * (b.t > .5 ? 5 : 0)); b.y += (hy - 6 - b.y) * Math.min(1, dt * (b.t > .5 ? 5 : 0)); sprite(g, "gem", t * 5, b.x, b.y); } else { g.fillStyle = b.c; g.fillRect(Math.round(b.x + Math.cos(b.a) * b.v * b.t), Math.round(b.y + Math.sin(b.a) * b.v * b.t), 2, 2); } }
      bits = bits.filter(b => b.t < (b.gem ? 1.3 : b.puff ? .34 : .5));
    };
  });

  // --- Dawn. The sun comes up as you reach it, the last bats burn, and everyone walks home.
  const mixer = {}; const mix = (a, b, k) => { k = Math.round(Math.max(0, Math.min(1, k)) * 24) / 24; const id = a + b + k; return mixer[id] ||= "rgb(" + [1, 3, 5].map(i => Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - k) + parseInt(b.slice(i, i + 2), 16) * k)) + ")"; };
  const dawn = document.querySelector(".dawn");
  if (dawn) stage(dawn, lamp => {
    let t = 0, up = 0, bats = Array.from({length: 11}, () => ({x: Math.random(), y: rnd(.08, .4), p: rnd(0, 9), out: rnd(.35, .95)}));
    return (g, W, H, dt) => {
      t += dt; up = Math.min(1, up + dt / 5); const e = 1 - (1 - up) ** 3, sx = W / 2, sy = H * (1.02 - .5 * e), R = Math.min(W * .15, H * .27);
      g.fillStyle = mix(P.k, "#7b5876", e); g.fillRect(0, 0, W, H);
      const bands = [["#2e1f52", "#91677f", 6.2], ["#4f3a86", "#a87888", 4.9], [P.w, "#c08c92", 3.75], [P.r, "#eab39c", 2.7], [P.o, P.a, 1.75]];
      bands.forEach(([a, b, k], i) => { const swell = 1 + .05 * Math.sin(t * .9 - i * .95); oval(g, sx, sy, R * k * swell * 1.3, R * k * swell * .92, mix(a, b, e), H); });
      sun(g, sx, sy, R, H, mix(P.o, P.a, e));
      const slide = t * 5;
      hill(g, W, H, H * .7, slide * .2, mix(P.v, "#a87888", e), 2); row(g, W, H * .7, slide * .2, 2, 300, ["tower", "tree", "fruit"], mix(P.v, "#a87888", e));
      hill(g, W, H, H * .79, slide * .5, mix(P.n, P.V, e * .75), 4); row(g, W, H * .79, slide * .5, 4, 88, ["fruit", "tree", "fence", "fruit"], mix(P.n, P.V, e * .75));
      const base = H * .9; hill(g, W, H, base, slide, P.n, 6); row(g, W, base, slide, 6, 83, ["grave", "fence", "cross", "fence"], P.n);
      bats.forEach(b => { if (up > b.out + .06) return; const x = b.x * W + Math.sin(t * .8 + b.p) * 22, y = b.y * H + Math.sin(t * 2 + b.p) * 6; up > b.out ? sprite(g, "puff", (up - b.out) * 66, x, y + 4) : sprite(g, "bat", t * 9 + b.p, x, y, false, up > b.out - .02); });
      const step = 21, lead = W / 2 + step * 2; HEROES.forEach((n, i) => { const x = lead - i * step, hop = lamp.in && Math.abs(lamp.x - x) < 11 && lamp.y > H * .6; sprite(g, n, [1, 0, 2, 0][Math.floor(t * 6 + i * .7) % 4], x, base + 7 - lift(x + slide, 6) - (hop ? Math.abs(Math.sin(t * 9)) * 9 : 0)); });
      hill(g, W, H, H * .985, slide * 1.3, P.k, 9);
      g.fillStyle = P.y; for (let i = 0; i < 26; i++) { const k = (t * .06 + i * .137) % 1, x = (i * 97.3 + Math.sin(t * .6 + i) * 9) % W; if (Math.sin(t * 2 + i * 1.9) > -.2) { g.globalAlpha = e; g.fillRect(Math.round(x), Math.round(H * (.95 - k * .8)), 1, 1); } } g.globalAlpha = 1;
    };
  });

  // --- Everyone on the page walks on the spot.
  const walkers = [...document.querySelectorAll("canvas[data-s]")];
  const paint = t => walkers.forEach((c, i) => { const f = ART[c.dataset.s], w = Math.max(...f.map(r => r[2])), h = Math.max(...f.map(r => r[3])); if (c.width !== w) { c.width = w; c.height = h; c.style.setProperty("--w", w); } const g = c.getContext("2d"); g.clearRect(0, 0, w, h); const k = "hero" in c.dataset ? [1, 0, 2, 0][Math.floor(t * 5 + i) % 4] : t * (w > 40 ? 2.4 : 4) + i * .6; sprite(g, c.dataset.s, still ? 0 : k, w / 2, h); });
  sheet.complete ? paint(0) : sheet.addEventListener("load", () => paint(0), {once: true});
  if (!still) setInterval(() => { if (!document.hidden && sheet.complete) paint(performance.now() / 1000); }, 125);
})();
