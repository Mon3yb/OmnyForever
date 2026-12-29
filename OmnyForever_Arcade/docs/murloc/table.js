// Paints the table of Crazy Murlocs into Media/MurlocTable.tga and Media/MurlocThings.tga.
//   node docs/murloc/table.js        (from the Module folder; needs nothing but node)
//
// MurlocTable.tga (512 x 512): the tavern and its table for the usual window, 440 x 305 at 1, 1; below it the signs with smooth edges and the things
// that stand about. MurlocThings.tga (512 x 512): the same tavern for a small window, 310 x 225 at 1, 1; below it the left half of the runner under
// the cards, 100 x 152, once for each school. Where a piece lies is written at PLACE; UI/MurlocBoard.lua has the same numbers and stretches the pieces.
const fs = require("fs"), path = require("path");
const S = 512, ROOT = path.join(__dirname, "..", "..");
const PLACE = {
  table: { sheet: 0, x: 1, y: 1, w: 440, h: 305 }, small: { sheet: 1, x: 1, y: 1, w: 310, h: 225 },
  wind: { sheet: 0, x: 1, y: 309, w: 128, h: 100 }, // which way play runs
  tip: { sheet: 0, x: 133, y: 309, w: 64, h: 64 }, rim: { sheet: 0, x: 201, y: 309, w: 64, h: 64 }, // the point of a pennant to the right, and its edge
  down: { sheet: 0, x: 269, y: 309, w: 64, h: 64 }, downRim: { sheet: 0, x: 337, y: 309, w: 64, h: 64 },
  shells: { sheet: 0, x: 33, y: 413, w: 26, h: 13 },
  chair: { sheet: 0, x: 63, y: 413, w: 38, h: 40 }, tenon: { sheet: 0, x: 105, y: 413, w: 69, h: 22 },
  mug: { sheet: 0, x: 178, y: 413, w: 24, h: 24 }, foam: { sheet: 0, x: 206, y: 413, w: 12, h: 4 }, // the clock: an empty mug; the beer in it is 12 x 15 at 3, 4
  mat: { sheet: 1, x: 1, y: 229, w: 100, h: 152, next: 102 }, // + next for every further school
};
const SCHOOLS = [{ sign: "#ffc24d", flat: "#e8693a", near: "#8c2a24" }, { sign: "#dff5ff", flat: "#4fa8e6", near: "#1f5f9c" },
  { sign: "#d9f58a", flat: "#7db83c", near: "#2f6e2c" }, { sign: "#ffd6ff", flat: "#b46ae0", near: "#5d2b93" }];

const sheets = [0, 1].map(() => new Float64Array(S * S * 4)); // r g b a, 0 to 255, 0 to 1
const rgba = c => [1, 3, 5].map(i => parseInt(c.substr(i, 2), 16)).concat(c.length > 7 ? parseInt(c.substr(7, 2), 16) / 255 : 1);
const mix = (a, b, t) => "#" + rgba(a).slice(0, 3).map((v, i) => Math.round(v * (1 - t) + rgba(b)[i] * t).toString(16).padStart(2, "0")).join("");
function over(sheet, x, y, [r, g, b, a]) {
  const at = (y * S + x) * 4, p = sheets[sheet], under = p[at + 3], all = a + under * (1 - a);
  if (all <= 0) return;
  [r, g, b].forEach((v, i) => { p[at + i] = (v * a + p[at + i] * under * (1 - a)) / all; });
  p[at + 3] = all;
}
// Paints within a place, in whole pixels. edge: how far its outermost pixels are repeated around it, so nothing bleeds in.
function paint(place, draw, seed = 375) {
  const { sheet, x: X, y: Y, w, h } = place, r = Math.round;
  const rnd = n => (seed = seed * 16807 % 2147483647) % n;
  const rect = (x, y, bw, bh, c) => {
    const col = rgba(c);
    for (let j = Math.max(0, r(y)); j < Math.min(h, r(y + bh)); j++) for (let i = Math.max(0, r(x)); i < Math.min(w, r(x + bw)); i++) over(sheet, X + i, Y + j, col);
  };
  const dot = (x, y, c) => rect(x, y, 1, 1, c);
  const oval = (x, y, rx, ry, c) => { for (let i = -ry; i <= ry; i++) { const a = r(rx * Math.sqrt(1 - i * i / (ry * ry))); rect(x - a, y + i, 2 * a + 1, 1, c); } };
  const art = (x, y, pal, rows) => rows.forEach((row, j) => [...row].forEach((p, i) => { if (p !== ".") dot(x + i, y + j, pal[p]); }));
  draw({ rect, dot, oval, art, rnd, w, h, r });
}
function bleed({ sheet, x, y, w, h }) {
  const p = sheets[sheet], copy = (tx, ty, fx, fy) => { for (let i = 0; i < 4; i++) p[(ty * S + tx) * 4 + i] = p[(fy * S + fx) * 4 + i]; };
  for (let j = 0; j < h; j++) { copy(x - 1, y + j, x, y + j); copy(x + w, y + j, x + w - 1, y + j); }
  for (let i = -1; i <= w; i++) { copy(x + i, y - 1, x + i, y); copy(x + i, y + h, x + i, y + h - 1); }
}

const dark = "#2b161b", light = "#e4a957", oak = "#874525", brass = "#c17d3d";

// The room: tide flats behind the arched windows, below them the bar and its shelves.
function harbour({ rect, oval, art, rnd, w, r }, rim, front) {
  const dark = "#2c1820", post = "#593027", sill = rim + 16, sea = rim - 10;
  rect(0, 0, w, sill, "#88b4af"); rect(0, sea - 6, w, 6, "#d4ba85");
  for (let i = 0; i < 40; i++) rect(rnd(w), rnd(sea), 6 + rnd(26), 1 + rnd(2), "#f3d9a763");
  for (let i = 0; i < w; i += 3) { const a = r(4 + 3 * Math.sin(i / 15) + rnd(3)); rect(i, sea - a, 3, a, "#648c83"); }
  rect(0, sea, w, sill - sea, "#447e81"); rect(0, sea, w, 3, "#66a69a");
  for (let i = 0; i < 130; i++) rect(rnd(w), sea + rnd(21), 2 + rnd(12), 1, "#eec98661");
  for (const x of [r(w * .21), r(w * .82)]) {
    rect(x, sea - 12, 1, 18, "#664038");
    for (let j = 0; j < 11; j++) rect(x - 1 - r(j * .65), sea - 9 + j, 1 + r(j * .65), 1, "#efd090");
    for (let j = 0; j < 8; j++) rect(x + 1, sea - 6 + j, 1 + r(j * .53), 1, "#bc7149");
    for (let j = 0; j < 3; j++) rect(x - 10 + j * 2, sea + 3 + j, 20 - j * 4, 1, "#63413c");
  }
  rect(0, 0, w, 9, dark); rect(0, 9, w, 2, "#713b28"); rect(0, 11, w, 1, "#b46637");
  for (const x of [3, r(w * .29), r(w * .7), w - 14]) {
    for (let i = 0; i < 15; i++) rect(x - 15 + i, 10 + i, 40 - 2 * i, 1, post);
    rect(x - 2, 0, 15, sill, dark); rect(x, 0, 11, sill, post); rect(x + 8, 0, 2, sill, "#a16137");
    for (let j = 0; j < 9; j++) rect(x + rnd(8), rnd(rim), 1, 3 + rnd(12), "#341c2290");
    for (let j = 0; j < 3; j++) rect(x - 2, 13 + j * 2, 15, 1, "#b67843");
  }
  for (let y = sill; y < front; y += 14) {
    rect(0, y, w, 12, "#4c2927"); rect(0, y, w, 1, "#78422a");
    for (let j = 0; j < 20; j++) rect(rnd(w), y + 2 + rnd(10), 5 + rnd(28), 1, "#28152066");
  }
  for (const left of [true, false]) {
    const x = left ? 0 : w - 39;
    for (let j = 0; j < 4; j++) {
      const a = x + j * 8, b = sill - 4 - rnd(9), color = ["#32736a", "#97643d", "#74413d", "#416373"][j];
      rect(a, b, 6, sill - b, dark); rect(a + 1, b + 1, 4, sill - b - 2, color);
      rect(a + 2, b - 4, 2, 6, color); rect(a + 1, b - 4, 4, 1, "#b5804b"); rect(a + 1, b + 1, 1, 3, "#c7bf86");
    }
    rect(x, sill, 39, 4, "#9f5830"); rect(x, sill + 4, 39, 3, dark);
    if (!left) continue;
    const lx = 21, ly = rim - 4;
    rect(lx, 0, 1, ly, dark); oval(lx, ly, 13, 14, "#ffab3526"); oval(lx, ly, 10, 11, "#ffab3530");
    art(lx - 6, ly - 9, { k: dark, b: "#945434", g: "#dc8d38", a: "#ffbf50", w: "#ffe496" }, [
      ".....kkk.....", "....kbgbk....", "...kbbggbk...", "..kbbbbbbbk..", ".kkkkkkkkkkk.", "..kbgaaaabk..", "..kbagwwagk..", "..kbawwwagk..", "..kbawwwagk..",
      "..kbawwwagk..", "..kbagwwagk..", "..kbgaaaagk..", ".kkkkkkkkkkk.", "..kbbggbbbk..", "...kkkkkkk...", ".....kbk....."]);
  }
  rect(0, 0, w, sill, "#34172238");
}

// The table: a clipped octagon of six boards, wider at the near end, with a deep lip; before it the rail my hand stands on.
function tavern(p, { rim, front, shoulder, toe, depth }) {
  const { rect, dot, oval, rnd, w, h, r } = p, edge = y => shoulder + (toe - shoulder) * (y - rim) / (front - rim);
  rect(0, 0, w, h, "#37202a");
  harbour(p, rim, front);
  rect(0, front, w, h - front, "#241720");
  for (let x = 0; x < w; x += 26) {
    rect(x, front, 24, h - front, "#38212a");
    for (let j = 0; j < 16; j++) rect(x + 1 + rnd(22), front + rnd(h - front), 1, 3 + rnd(17), "#180f1a4d");
  }
  const foot = r(edge(front));
  for (let i = 0; i < depth + 5; i++) {
    const x = foot + Math.floor(i * .25);
    rect(x, front - 5 + i, w - 2 * x, 1, dark); rect(x + 2, front - 5 + i, w - 2 * x - 4, 1, i < 7 ? "#8f4528" : i < depth ? "#482224" : "#6e3827");
  }
  rect(foot + 5, front + 2, w - 2 * foot - 10, 1, "#b56434"); rect(foot + 7, front + depth - 6, w - 2 * foot - 14, 1, "#20141a");
  for (const x of [foot + 5, w - foot - 12]) { rect(x, front, 7, depth - 2, dark); rect(x + 1, front, 5, depth - 3, "#7f4e32"); rect(x + 1, front + 3, 5, 2, brass); rect(x + 2, front + 8, 2, 2, light); }
  rect(0, h - 10, w, 10, dark); rect(0, h - 8, w, 8, oak); rect(0, h - 8, w, 1, light); rect(0, h - 4, w, 2, "#5a2920");
  for (let j = 0; j < 20; j++) rect(rnd(w), h - 7 + rnd(3), 4 + rnd(17), 1, "#bf6d33");
  const inset = y => r(edge(y)) + Math.max(0, 10 - (y - rim) * 2, 15 - (front - y) * 2);
  for (let y = rim - 1; y <= front + 1; y++) { const x = inset(y) - 2; rect(x, y, w - 2 * x, 1, dark); }
  const boards = ["#874425", "#914e2b", "#8c4729", "#95522e", "#834328", "#8b4828"], step = Math.floor((front - rim) / 6);
  for (let k = 0; k < 6; k++) {
    const y = rim + step * k, bh = k === 5 ? front - y : step;
    for (let i = 0; i < bh; i++) { const x = inset(y + i); rect(x, y + i, w - 2 * x, 1, i === 0 ? "#532621" : i === 1 ? "#b56735" : boards[k]); }
    const start = inset(y) + 8, width = w - start * 2 - 33;
    for (let i = 0; i < width * .26; i++) {
      const x = start + rnd(width), v = y + 2 + rnd(bh - 3), len = 2 + rnd(28), col = rnd(2) ? "#401b1c42" : "#f9a55032";
      rect(x, v, len, 1, col); if (len > 12) rect(x + len, v - 1, 4, 1, col);
    }
    for (let i = 0; i < 3; i++) {
      const x = start + 14 + rnd(width - 12), v = y + 5 + rnd(bh - 9);
      oval(x, v, 10, 3, "#c874373f"); oval(x, v, 8, 2, "#5224207a"); oval(x, v, 6, 1, "#ac5b2c");
      rect(x - 3, v, 6, 1, "#5a2820"); rect(x - 17, v, 9, 1, "#54231c70"); rect(x + 8, v - 1, 14, 1, "#54231c70");
    }
  }
  for (let y = rim; y < front; y++) { // late afternoon light, cut by the window frame; a lip on both sides
    const x = inset(y), shift = r((y - rim) * .54);
    for (const [a, b] of [[4, 38], [44, 56], [68, 77]]) { const start = Math.max(x, x + a - shift); if (start < x + b - shift) rect(start, y, x + b - shift - start, 1, "#ffb73d35"); }
    if (y > rim + 2 && y < front - 5) rect(w - x - 20, y, 20, 1, "#34141f22");
    for (const left of [true, false]) {
      const strip = (a, b, c) => rect(left ? x + a : w - x - a - b, y, b, 1, c);
      strip(0, 6, "#4f261f"); strip(0, 1, brass); strip(1, 3, "#aa5c2e"); strip(1, 1, light); strip(5, 1, "#d18a4380");
    }
  }
  for (const [y, c] of [[rim, light], [rim + 1, brass], [rim + 2, "#532621"], [front - 5, "#5f2d20"], [front - 4, brass], [front - 3, light], [front - 2, "#ac552c"], [front - 1, "#74351f"], [front, "#37191c"]]) {
    const x = inset(y); rect(x, y, w - 2 * x, 1, c);
  }
  for (const y of [rim + 4, front - 6]) for (const x of [inset(y) + 4, w - inset(y) - 5]) { oval(x, y, 3, 3, dark); oval(x, y, 2, 2, brass); rect(x - 1, y - 1, 2, 2, light); dot(x + 1, y + 1, oak); }
}

// The woven runner in the colour that counts, its left half; the right one is the same mirrored.
function weave({ rect, dot, rnd, w: half, h }, s) {
  const w = half * 2, thread = mix(s.sign, "#d49c47", .43), trim = mix(s.flat, "#ffd275", .33), field = mix(s.near, "#211829", .28);
  for (let y = 0; y < h; y++) {
    const x = Math.max(0, 8 - y, 9 - h + y);
    rect(x + 1, y, w, 1, "#32141b85");
    if (y >= h - 2) continue;
    rect(x, y, w, 1, "#331e27");
    if (y === 0 || y === h - 3) continue;
    rect(x + 1, y, w, 1, y === 1 || y === h - 4 ? thread : field);
    dot(x + 2, y, trim); if (y % 3 === 0) dot(x + 2, y, thread);
  }
  for (let i = 0; i < half * h / 42; i++) rect(6 + rnd(half - 7), 5 + rnd(h - 10), 1 + rnd(3), 1, rnd(2) ? "#fff1c313" : "#12091a1c");
  for (let y = 10; y < h - 9; y += 8) { for (let i = -2; i <= 2; i++) rect(6 - 2 + Math.abs(i), y + i, 5 - Math.abs(i) * 2, 1, trim); dot(6, y, field); }
  for (const y of [3, h - 6]) for (let x = 10; x < half; x += 4) rect(x, y, 2, 1, trim);
}

// Smooth shapes: polygons in a box of vw x vh, filled and with an edge as thick as told.
function shape(place, vw, vh, list) {
  const N = 5, { sheet, x: X, y: Y, w, h } = place;
  const inside = (q, x, y) => { let odd = false; for (let i = 0, j = q.length - 1; i < q.length; j = i++) { const [a, b] = q[i], [d, e] = q[j]; if ((b > y) !== (e > y) && x < (d - a) * (y - b) / (e - b) + a) odd = !odd; } return odd; };
  const far = (q, open, x, y) => { let best = 1e9; for (let i = 0; i < q.length - (open ? 1 : 0); i++) { const [a, b] = q[i], [d, e] = q[(i + 1) % q.length], l = (d - a) ** 2 + (e - b) ** 2, t = Math.max(0, Math.min(1, ((x - a) * (d - a) + (y - b) * (e - b)) / l)); best = Math.min(best, Math.hypot(x - a - t * (d - a), y - b - t * (e - b))); } return best; };
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const sum = [0, 0, 0, 0];
    for (let m = 0; m < N * N; m++) {
      const x = (i + (m % N + .5) / N) * vw / w, y = (j + (Math.floor(m / N) + .5) / N) * vh / h;
      let c = null;
      for (const s of list) { if (s.fill && inside(s.q, x, y)) c = s.fill; if (s.line && far(s.q, s.open, x, y) <= s.line / 2 && (!s.within || inside(s.within, x, y))) c = s.stroke; }
      if (c) { const v = rgba(c); for (let k = 0; k < 3; k++) sum[k] += v[k]; sum[3]++; }
    }
    if (sum[3]) over(sheet, X + i, Y + j, [sum[0] / sum[3], sum[1] / sum[3], sum[2] / sum[3], sum[3] / N / N]);
  }
}

// See-through pixels are dark, so no shrunk piece gets a bright rim; those of the white pennants stay white.
sheets.forEach((p, n) => { for (let i = 0; i < S * S; i++) { p[i * 4] = 43; p[i * 4 + 1] = 22; p[i * 4 + 2] = 27; } if (n === 0) for (let y = 307; y < 376; y++) for (let x = 131; x < 405; x++) p.fill(255, (y * S + x) * 4, (y * S + x) * 4 + 3); });
paint(PLACE.table, p => tavern(p, { rim: 34, front: 189, shoulder: 47, toe: 28, depth: 27 }));
paint(PLACE.small, p => tavern(p, { rim: 25, front: 134, shoulder: 33, toe: 20, depth: 23 }));
SCHOOLS.forEach((s, i) => { const at = { ...PLACE.mat, x: PLACE.mat.x + i * PLACE.mat.next }; paint(at, p => weave(p, s)); });
paint(PLACE.shells, ({ oval, art }) => {
  oval(13, 10, 11, 2, "#30151c75");
  art(2, 1, { k: "#603127", p: "#cf7960", a: "#ebb071", h: "#ffda8b", b: "#9c4d39" }, [
    "....kkkkk.........", "..kkahhahkk.......", ".khphahaphak......", "kahpahpahphk......", "kapapahapapk......", "kbpapapappbk...kk.", ".kbppapppbk...khak", "..kkbppbkk....kapk", "....kaak...kk..kk.", "....kkkk..kpak...."]);
});
paint(PLACE.chair, ({ rect, dot, oval, w, h }) => { // it stands behind a player at the side
  const cx = (w - 1) / 2 | 0, rx = cx - 2, cy = 19, ry = 18;
  oval(cx, cy + ry - 1, rx + 2, 3, "#21101b9c");
  for (const [d, c] of [[0, dark], [1, brass], [2, "#713325"], [3, "#432329"]]) { rect(cx - rx + d, cy - ry + 3 + d, rx * 2 + 1 - 2 * d, ry * 2 - 5 - 2 * d, c); rect(cx - rx + 3 + d, cy - ry + d, rx * 2 - 5 - 2 * d, ry * 2 + 1 - 2 * d, c); }
  for (const x of [cx - rx + 1, cx + rx - 1]) { rect(x - 1, cy - ry + 2, 3, ry * 2, dark); rect(x, cy - ry + 3, 1, ry * 2 - 2, oak); rect(x - 1, cy - ry + 1, 3, 3, brass); dot(x - 1, cy - ry + 1, light); }
  rect(cx - rx, cy + ry - 1, rx * 2 + 1, 3, dark); rect(cx - rx + 1, cy + ry - 1, rx * 2 - 1, 1, brass);
});
paint(PLACE.tenon, ({ rect, dot, w, h }) => { // my own place in the rail
  rect(0, 0, w, h, dark); rect(1, 1, w - 2, h - 2, "#502724"); rect(1, 1, w - 2, 1, brass); rect(1, h - 2, w - 2, 1, "#90502d");
  for (const y of [3, h - 5]) for (const x of [3, w - 5]) { rect(x, y, 2, 2, "#a76d37"); dot(x, y, light); }
});
paint(PLACE.mug, ({ rect, dot }) => {
  const pale = "#d3ebe8", glass = "#8fb3b8", deep = "#557880";
  rect(17, 5, 5, 4, dark); rect(17, 14, 5, 4, dark); rect(19, 6, 5, 11, dark); // the handle, open in the middle
  rect(17, 6, 4, 2, pale); rect(20, 7, 3, 2, pale); rect(21, 9, 2, 6, glass); rect(17, 15, 4, 2, glass); rect(20, 14, 3, 2, glass);
  rect(1, 2, 16, 21, dark); rect(2, 3, 14, 19, "#33232b");
  rect(2, 2, 1, 20, pale); rect(15, 2, 1, 20, glass); rect(1, 2, 1, 2, dark);
  rect(2, 19, 14, 1, pale); rect(2, 20, 14, 2, glass); for (const x of [4, 7, 10, 13]) rect(x, 20, 1, 2, deep);
});
paint(PLACE.foam, ({ art }) => art(0, 0, { w: "#fffbe8", c: "#ecdcb4" }, ["..ww...www..", ".wwwwwwwwwww", "wwwwwwwwwwww", "wcwwwcwwwcww"]));
const arrow = [[6, 38], [6, 21], [18, 9], [41, 9], [41, 1], [60, 15], [41, 29], [41, 21], [22, 21], [17, 26], [17, 38]], back = [[58, 25], [58, 35], [48, 45], [11, 45], [11, 37], [45, 37], [50, 32], [50, 31]];
shape(PLACE.wind, 64, 50, [{ q: arrow, fill: "#ffda76", line: 3, stroke: "#382020" }, { q: back, fill: "#b78144", line: 2, stroke: "#382020" }]);
// The point of a pennant, drawn as it is in the usual window: 19 x 49 to the right, 74 x 16 downwards; its edge is 2 thick, on the inside.
const right = [[0, 0], [19, 24.5], [0, 49]], down = [[0, 0], [74, 0], [37, 16]];
shape(PLACE.tip, 19, 49, [{ q: right, fill: "#ffffff" }]); shape(PLACE.rim, 19, 49, [{ q: right, open: true, line: 4.4, stroke: "#ffffff", within: right }]);
shape(PLACE.down, 74, 16, [{ q: down, fill: "#ffffff" }]); shape(PLACE.downRim, 74, 16, [{ q: [[0, 0], [37, 16], [74, 0]], open: true, line: 4.4, stroke: "#ffffff", within: down }]);
for (const [name, at] of Object.entries(PLACE)) if (["table", "small", "mat", "tip", "rim", "down", "downRim"].includes(name)) for (let i = 0; i < (at.next ? 4 : 1); i++) bleed({ ...at, x: at.x + i * (at.next || 0) });

["MurlocTable", "MurlocThings"].forEach((name, n) => {
  const head = Buffer.alloc(18), px = Buffer.alloc(S * S * 4), p = sheets[n]; head[2] = 2; head.writeUInt16LE(S, 12); head.writeUInt16LE(S, 14); head[16] = 32; head[17] = 8;
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const a = (y * S + x) * 4, b = ((S - 1 - y) * S + x) * 4; px[b] = Math.round(p[a + 2]); px[b + 1] = Math.round(p[a + 1]); px[b + 2] = Math.round(p[a]); px[b + 3] = Math.round(p[a + 3] * 255); }
  fs.writeFileSync(path.join(ROOT, "Media", name + ".tga"), Buffer.concat([head, px, Buffer.alloc(8), Buffer.from("TRUEVISION-XFILE.\0", "latin1")]));
});
