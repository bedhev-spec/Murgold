// The minimap button: the murloc looks over a big gold coin with a G.
const P = require("./paint.js"), { N, smooth, clamp, hex, fbm } = P;
const C = 512, R = 404; // centre and radius of the ring
const src = P.cutout(), out = P.image();
const ramp = (list, t) => P.ramp(list.map(hex), t);

// Night blue ground inside a gold ring
P.over(out, P.fill(P.disc(C, C, R - 4), (x, y) => ramp(["#04060f", "#070b1c", "#0b1230", "#121c44"], clamp(1.02 - Math.hypot(x - 440, y - 420) / 560))));
const rg = P.ring(C, C, R, 40);
P.tint(out, P.mul(P.blur(P.shift(rg.a, 8, 14), 12), P.disc(C, C, R)), hex("#0a0814"), .6, "multiply");
P.over(out, P.ink(P.goldLayer(rg, { lift: .16 }), 5));

// Face, with the near eye of the mascot twice
const face = P.shape([[216, 620, 1], [206, 330], [300, 150], [430, 130], [512, 170], [594, 130], [724, 150], [818, 330], [808, 620, 1]], 2);
P.over(out, P.ink(P.fill(face, (x, y) => ramp(["#1c5a58", "#3f9c8c", "#8fd6b4"], clamp(1.2 - (y - 100) / 420))), 6));
const EY = 282, ER = 138;
for (const ex of [362, 662]) P.over(out, P.ink(P.fill(P.disc(ex, EY, ER), (x, y) => {
  const i = (Math.round(438 + (y - EY) / ER * 110) * N + Math.round(497 + (x - ex) / ER * 110)) * 4;
  return [src.d[i], src.d[i + 1], src.d[i + 2]];
}), 5));

// Coin: milled edge, bright raised rim, dark groove, bright face, the letter, one broad shine. Flat and bright, to read as gold at 30 px.
const GOLD = ["#8a4a04", "#d08a0a", "#ffc414", "#ffe040", "#fff49a", "#fffdea"], CY = 672, CR = 330;
const light = (x, y) => ((C - x) * .6 + (CY - y) * .8) / CR; // 1 at the top left
const wear = (x, y) => fbm(x / 60, y / 60) * .04 + fbm(x / 9, y / 16) * .015;
const edge = P.blur(P.field((x, y) => clamp(CR + 7 * Math.cos(Math.atan2(y - CY, x - C) * 30) - Math.hypot(x - C, y - CY) + .5)), 1.5), coin = P.image();
P.over(coin, P.fill(edge, (x, y) => ramp(GOLD, .5 + light(x, y) * .42 + wear(x, y))));
P.tint(coin, P.disc(C, CY, CR * .8, 3), hex("#8a4604"));
P.over(coin, P.fill(P.disc(C + 5, CY + 7, CR * .735, 3), (x, y) => ramp(GOLD, .56 + light(x, y) * .2 + wear(x, y))));
const letter = P.blur(P.field((x, y) => {
  const k = CR / 326, X = (x - C) / k, Y = (y - CY) / k, d = Math.hypot(X / .92, Y), a = Math.atan2(Y, X);
  return (d > 92 && d < 158 && !(a > -.75 && a < 0)) || (X > 14 && X < 145 && Y > -8 && Y < 48) ? 1 : 0;
}), 2), field = P.disc(C, CY, CR * .72, 3);
P.over(coin, P.fill(P.shift(letter, 9, 11), hex("#fff6b0")), field);
P.over(coin, P.fill(letter, (x, y) => ramp(["#6a3002", "#a85a06"], .5 + light(x, y))), field);
const shine = P.field((x, y) => { const s = ((x - C) * .8 + (y - CY) * .6) / CR; return smooth(.05, 0, Math.abs(s + .5) - .1) * .8 + smooth(.03, 0, Math.abs(s + .27) - .03) * .6; });
P.tint(coin, P.mul(shine, P.disc(C, CY, CR * .97)), hex("#fffbe0"), .8);
P.tint(out, P.mul(P.blur(P.shift(edge, 0, -10), 20), P.channel(out, 3)), hex("#0a1408"), .75, "multiply");
P.over(out, P.ink(coin, 13, "#3a1a04", 1));

// Fingers on its rim
for (const x of [204, 820]) for (const [dx, dy] of [[0, 0], [x < C ? 32 : -32, -56]]) {
  const X = x + dx, Y = 540 + dy, f = P.shape([[X - 46, Y], [X - 20, Y - 33], [X + 20, Y - 33], [X + 46, Y], [X + 20, Y + 33], [X - 20, Y + 33]], 1.5);
  P.over(out, P.ink(P.fill(f, (u, v) => ramp(["#2a7468", "#58b49c", "#b4ecc8"], clamp(.9 - (v - Y + 30) / 80))), 7));
}
P.save("minimap.png", out);
