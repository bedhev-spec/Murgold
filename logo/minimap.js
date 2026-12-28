// The minimap button: the murloc looks over a big gold coin.
const P = require("./paint.js"), { N, smooth, clamp, hex } = P;
const C = 512, R = 404; // centre and radius of the ring
const src = P.cutout(), out = P.image();
const ramp = (list, t) => P.ramp(list.map(hex), t);

// Green field inside a gold ring
P.over(out, P.fill(P.disc(C, C, R - 4), (x, y) => ramp(["#0e3a14", "#1c6424", "#2f9438", "#74cc58"], clamp(1.02 - Math.hypot(x - 440, y - 420) / 560))));
const rg = P.ring(C, C, R, 40);
P.tint(out, P.mul(P.blur(P.shift(rg.a, 8, 14), 12), P.disc(C, C, R)), hex("#0a0814"), .6, "multiply");
P.over(out, P.ink(P.goldLayer(rg, { lift: .16 }), 5));

// Face, with the near eye of the mascot twice
const face = P.fill(P.shape([[216, 620, 1], [206, 330], [300, 150], [430, 130], [512, 170], [594, 130], [724, 150], [818, 330], [808, 620, 1]], 2), (x, y) => ramp(["#1c5a58", "#3f9c8c", "#8fd6b4"], clamp(1.2 - (y - 100) / 420)));
P.over(out, P.ink(face, 6));
const EY = 282, ER = 138;
for (const ex of [362, 662]) P.over(out, P.ink(P.fill(P.disc(ex, EY, ER), (x, y) => {
  const X = 497 + (x - ex) / ER * .95 * 116, Y = 438 + (y - EY) / ER * .95 * 116, i = (Math.round(Y) * N + Math.round(X)) * 4;
  return [src.d[i], src.d[i + 1], src.d[i + 2]];
}), 5));

// Coin
const CY = 676, disk = P.coin(326, 34, { reeds: 30, crop: [0, 1.15] }), cg = P.march((x, y, z) => disk(x - C, y - CY, z), [170, 334, 854, 1018], 70, -70);
const coin = P.goldLayer(cg, { lift: .3, sheen: [C, CY, 326] });
P.tint(coin, P.map(P.disc(C, CY, 262, 3), (v, i) => v * smooth(33, 29, cg.z[i])), hex("#f0b43c"), .6, "multiply");
P.tint(out, P.mul(P.blur(P.shift(cg.a, 0, -16), 14), P.channel(out, 3)), hex("#10240c"), .7, "multiply");
P.over(out, P.ink(coin, 8));

// Fingers on its rim
for (const x of [214, 810]) for (const [dx, dy] of [[0, 0], [x < C ? 34 : -34, -52]]) {
  const X = x + dx, Y = 560 + dy, f = P.shape([[X - 44, Y], [X - 20, Y - 32], [X + 20, Y - 32], [X + 44, Y], [X + 20, Y + 32], [X - 20, Y + 32]], 1.5);
  P.over(out, P.ink(P.fill(f, (u, v) => ramp(["#2a7468", "#58b49c", "#b4ecc8"], clamp(.9 - (v - Y + 30) / 80))), 6));
}
P.save("minimap.png", out);
