// Idea C, "The gold farmer": a straw hat torn by his crest, and a harvest of solid gold wheat in front of him.
const P = require("./paint.js"), { N, mix, smooth, clamp, hex, fbm, noise } = P;
const S = .88, OX = 45, OY = 158; // murloc on the canvas
const put = (im, s, ox, oy) => P.resize(im, N, N, [-ox / s, -oy / s, N / s, N / s]);
const only = (im, mask) => { const o = P.image(); o.d.set(im.d); for (let i = 0; i < mask.d.length; i++) o.d[i * 4 + 3] *= mask.d[i]; return o; };
const src = P.cutout(), murloc = put(src, S, OX, OY), out = P.image();
const M = pts => pts.map(([x, y, c]) => [x * S + OX, y * S + OY, c]);

// Hat: brim and crown woven in rows
const H = [488, 392], hm = P.turn(-.3, .1, -.2), BR = 330, CR = 158, CH = 138;
const weave = (s, a, k) => {
  const row = Math.floor(s / 17), f = s / 17 - row, q = 1 - (2 * f - 1) ** 2, odd = row & 1;
  return Math.sqrt(Math.max(0, q)) * 5 + Math.sin(a * k + odd * Math.PI + (f - .5) * (odd ? 2.4 : -2.4)) * 1.6 * q;
};
const hat = (x, y, z) => {
  const p = P.apply(hm, x - H[0], y - H[1], z), r = Math.hypot(p[0], p[2]), a = Math.atan2(p[2], p[0]);
  const edge = BR + noise(a * 9, 3) * 8 + noise(a * 60, 1) * 4;
  const wave = 13 * Math.sin(a * 2 + .5) + 8 * Math.sin(a * 3 + 2) - 26 * smooth(170, BR, r) * Math.abs(Math.cos(a));
  const brim = P.smax(Math.abs(p[1] - wave * smooth(140, 300, r)) - 7 - (r < BR + 30 ? weave(r, a, 92) * .8 : 0), r - edge, 7);
  const near = r < 220 && p[1] < 20 && p[1] > -CH - 40;
  let crown = P.smax(r - CR + 20 * smooth(0, -CH, p[1]) - (near ? weave(400 - p[1], a, 44) : 0), -CH - p[1] - (near ? weave(r + 8, a, 30) * .7 : 0), 40);
  crown = P.smax(crown, p[1] - 4, 6);
  return P.smin(brim, crown, 10) * .62;
};
const hg = P.march(hat, [90, 120, 940, 620], 420, -420, 1);
const STRAW = ["#33190a", "#79501e", "#bd903e", "#e6c674", "#f9e8b2", "#fffbe8"].map(hex), LEATHER = ["#140805", "#3b1d10", "#6d3d22", "#a5673c"].map(hex);
const straw = P.shade(hg, (i, x, y, z, n, ao, sh) => {
  const p = P.apply(hm, x - H[0], y - H[1], z), r = Math.hypot(p[0], p[2]), a = Math.atan2(p[2], p[0]), diff = Math.max(0, P.dot(n, P.LIGHT));
  const crown = p[1] < -8 && r < CR + 16, band = crown && p[1] > -50;
  let t = (.2 + diff * .8 * mix(.4, 1, sh)) * mix(.32, 1, ao) + noise(a * 90, Math.floor((crown ? p[1] : r) / 17) * 5) * .06 + fbm(x / 40, y / 40) * .05;
  t *= mix(.55, 1, smooth(0, .35, n[2]));
  return P.ramp(band ? LEATHER : STRAW, t);
});

// Head: what stood above the brim is gone; the bulging eyes stay in front of the brim
const head = only(murloc, P.field((x, y) => smooth(-8, 8, (y - H[1]) + (x - H[0]) * .2)));
const eye1 = P.shape(M([[372, 470], [378, 400], [410, 350], [470, 321], [530, 322], [590, 350], [625, 395], [628, 440], [560, 560], [420, 560]]), .8);
const eye2 = P.shape(M([[731, 318], [738, 298], [754, 288], [772, 286], [792, 293], [812, 308], [842, 345], [870, 400], [870, 460], [800, 430], [760, 370]]), .8);
const front = P.map(eye1, (v, i) => Math.max(v, eye2.d[i]));
P.tint(head, P.mul(P.blur(P.shift(hg.a, 4, 40), 14), P.map(front, v => 1 - v * .6)), hex("#3a2214"), .75, "multiply");

// Round window on a green field, inside a gold ring
const RC = [479, 627], RR = 352;
P.over(out, P.fill(P.disc(...RC, RR - 4), (x, y) => P.ramp(["#0e2410", "#1c4420", "#33702c", "#6b9c3c"].map(hex), clamp(1.05 - Math.hypot(x - 420, y - 560) / 380) + fbm(x / 70, y / 40) * .1)));
const rg = P.ring(...RC, RR, 23), rim = P.ink(P.goldLayer(rg, { lift: .12 }), 3);
P.tint(out, P.blur(P.shift(rg.a, 8, 14), 10), hex("#0a1408"), .8, "multiply");
P.over(out, rim);
P.tint(out, P.blur(P.shift(P.channel(head, 3), 10, 16), 12), hex("#1a1006"), .7, "multiply");
P.over(out, P.ink(head, 2.6));
P.over(out, rim, P.field((x, y) => smooth(RC[1] + 200, RC[1] + 225, y))); // the ring passes in front of the chest

// Coin tucked in the hatband
const CO = [382, 372], cm = P.turn(.05, .3, -.25), disk = P.coin(62, 9, { reeds: 36, dents: 1 });
const cg = P.march((x, y, z) => disk(...P.apply(cm, x - CO[0], y - CO[1], z)), [300, 290, 470, 460], 60, -60);
const band = P.map(hg.a, (v, i) => { if (!v) return 0; const p = P.apply(hm, i % N - H[0], Math.floor(i / N) - H[1], hg.z[i]); return p[1] < -8 && p[1] > -50 && Math.hypot(p[0], p[2]) < CR + 16 ? 1 : 0; });
P.tint(straw, P.blur(P.shift(front, 4, -6), 9), hex("#3a1c08"), .75, "multiply");
P.tint(straw, P.mul(P.blur(P.shift(cg.a, 8, 9), 7), P.map(band, v => 1 - v)), hex("#4a2206"), .85, "multiply");
P.tint(out, P.mul(P.blur(P.shift(hg.a, 6, 22), 12), P.map(P.channel(head, 3), v => 1 - v)), hex("#1a1006"), .6, "multiply");
P.over(out, P.ink(straw, 3));
P.over(out, P.ink(P.goldLayer(cg, { sheen: [...CO, 62], lift: .2 }), 2.8), P.map(P.blur(band, .8), v => 1 - v));
P.over(out, only(murloc, front));

// Crest tips that tore through the top of the hat
const hole = [478, 272], tilt = x => (x - hole[0]) * .2;
P.over(out, P.fill(P.blur(P.field((x, y) => Math.hypot((x - hole[0]) / 100, (y - hole[1] + tilt(x)) / 20) < 1 ? .85 : 0), 4), hex("#2a1206")));
const tuft = P.image(); tuft.d.set(src.d);
const lobe = P.shape([[180, -10, 1], [180, 110, 1], [196, 98], [235, 76], [272, 96], [287, 130], [300, 168], [328, 210], [358, 262], [370, 310, 1], [640, 310, 1], [660, -10, 1]], .8);
const cut = P.field((x, y) => smooth(5, -3, y - hole[1] - 10 * Math.sqrt(Math.max(0, 1 - ((x - hole[0]) / 90) ** 2)) - noise(x / 7, 3) * 7 + tilt(x)));
P.over(out, P.ink(only(put(only(tuft, lobe), .74, 128, 88), cut), 2.6));
const bits = []; for (let k = 0; k < 23; k++) { // broken straws round the hole
  const u = (k - 11) / 11, x = hole[0] + u * 92, y = hole[1] - tilt(x) + 14 * Math.sqrt(1 - u * u * .95) + 3, l = 8 + 46 * noise(k * 3.7, 5) ** 2 + 8 * (k % 3);
  bits.push([[x, y + 7, 0], [x + u * 14 + noise(k * 5.3, 9) * 26, y - l, 8]]);
}
const bg = P.march((x, y, z) => { let d = 1e9; for (const [a, b] of bits) d = Math.min(d, P.capsule([x, y, z], a, b, 3.8, 2.4)); return d * .9; }, [360, 180, 600, 320], 30, -20);
P.over(out, P.ink(P.shade(bg, (i, x, y, z, n, ao) => P.ramp(STRAW, (.25 + Math.max(0, P.dot(n, P.LIGHT)) * .6) * mix(.5, 1, ao))), 2));

// Stalk of solid gold wheat between his teeth: curved stem, then a drooping ear
const Q = (([[a, b], [c, d], [e, f]]) => t => [(1 - t) ** 2 * a + 2 * t * (1 - t) * c + t * t * e, (1 - t) ** 2 * b + 2 * t * (1 - t) * d + t * t * f])([[640, 742], [790, 752], [874, 900]]);
const parts = [], add = (a, b, ra, rb) => parts.push([a, b, ra, rb]);
for (let k = 0; k < 20; k++) add([...Q(k / 20 * .9), 34], [...Q((k + 1) / 20 * .9), 34], 9 - k * .05, 8.95 - k * .05);
for (let k = 0; k < 7; k++) for (const side of [-1, 1, 0]) { // plump grains, each with its awn
  const t = .44 + (k + (side ? 0 : .5)) * .083, [gx, gy] = Q(t), [hx, hy] = Q(t + .02), a = Math.atan2(hy - gy, hx - gx) + side * .5, c = Math.cos(a), v = Math.sin(a);
  const x = gx - Math.sin(a) * side * 13, y = gy + Math.cos(a) * side * 13, z = side ? 40 : 58, l = 40 - k;
  add([x + c * 12, y + v * 12, z], [x + c * l, y + v * l, z], 15.5 - k * .5, 12 - k * .5); add([x + c * l, y + v * l, z], [x + c * (l + 20), y + v * (l + 20), z], 11 - k * .5, 2);
  if (side) add([x + c * (l + 14), y + v * (l + 14), z], [x + c * (l + 66), y + v * (l + 66), z + 4], 3.4, 1.4);
}
const wheat = (x, y, z) => {
  let d = 1e9; for (const [a, b, ra, rb] of parts) if (Math.abs(x - a[0]) < 90 && Math.abs(y - a[1]) < 90) d = Math.min(d, P.capsule([x, y, z], a, b, ra, rb));
  return Math.min(d, 40) * .85;
};
const wg = P.march(wheat, [620, 700, 1010, 1024], 120, -20), gw = P.ink(P.goldLayer(wg, { lift: .2, ink: .7 }), 3);
P.tint(out, P.blur(P.shift(wg.a, 10, 15), 8), hex("#3a1a0a"), .8, "multiply");
P.over(out, gw);
P.over(out, only(murloc, P.shape([[588, 750, 1], [612, 734], [624, 720], [631, 716], [638, 722], [643, 738], [648, 752], [648, 764, 1], [642, 766, 1], [618, 762]], .8))); // his own lower tooth holds the stalk
P.save("c.png", out, [36, 74, 960, 960]);
