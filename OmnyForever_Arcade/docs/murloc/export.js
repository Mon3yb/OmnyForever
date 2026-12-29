// Paints the parts of the players' murlocs into Media/Murlocs.tga and writes UI/MurlocArt.lua, which says where each one lies.
//   node docs/murloc/export.js        (from the Module folder; needs nothing but node)
//
// A murloc is 32 x 32, 3/4 view to the right, and has four faces: idle, on (its turn), shout (Mrgl!), asleep (a dummy plays).
// part("hat", "straw", "Straw hat", { pal, back, draw, front, noNear, glass, lock }):
//   pal: letters of its own -> "#hex", besides those of PAL
//   back(a, face): behind the body; draw(a, face): in its place (coat: on the shoulders; hat: on the skull, behind the eyes; eyes, chin: over
//   the head); front(a, face): before everything else. In them: a.layer(b => { b.box, b.oval, b.poly, b.line, b.art, b.p }), as often as wanted;
//   every layer gets its own dark outline, a.layer(fn, true) none.
//   noNear: the part covers the near eye (a patch); glass: the far eye lies behind glass. lock: the feat it comes with (Core/Murloc.lua has it, too).
// What a part is called, its order and its lock are Core/Murloc.lua's; tests/murloc_spec.lua checks that every one of them has its pictures.
const fs = require("fs"), path = require("path"), vm = require("vm");
const ROOT = path.join(__dirname, "..", ".."), S = 32, CELL = 34, W = 1024, H = 256, PER_ROW = Math.floor(W / CELL);
const FACES = ["idle", "on", "shout", "asleep"];
const COLORS = { mint: "#78dfa9", violet: "#b98cf5", amber: "#f2b249", blue: "#6cb2f6", red: "#f17373", pink: "#f79ad3", lime: "#d8e06a", sand: "#d0a27c", sea: "#5fd4dc", ghost: "#dfe5f2" };
const PAL = { k: "#140d24", y: "#ffe064", w: "#ffffff", r: "#e8603a", o: "#ffb04a", p: "#a82c4c", v: "#b98cf5", n: "#f1e6d2", m: "#cbb89a", s: "#5b4a66", b: "#8a5a34",
  G: "#7fc45a", Z: "#e8c653", E: "#ff9a7a", U: "#bfe6ff" };
const PARTS = [];
const world = vm.createContext({ Math, part: (slot, id, name, def = {}) => PARTS.push({ slot, id, name, ...def }) });
for (const f of ["parts.js", "parts-more.js"]) vm.runInContext(fs.readFileSync(path.join(__dirname, f), "utf8"), world, f);

const mix = (hex, to, t) => "#" + [1, 3, 5].map(i => Math.round(parseInt(hex.substr(i, 2), 16) * (1 - t) + parseInt(to.substr(i, 2), 16) * t).toString(16).padStart(2, "0")).join("");
const blank = () => Array.from({ length: S }, () => Array(S).fill("."));

// One picture: draw(a) with the letters of pal; g d l: the skin of a colour.
function paint(draw, pal = {}, skin) {
  const out = blank(), own = { ...PAL, ...(skin && { g: skin, d: mix(skin, "#140d24", .42), l: mix(skin, "#ffffff", .45) }), ...pal };
  let t = null;
  const p = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < S && y < S) t[y][x] = c; };
  const on = (x, y) => x >= 0 && y >= 0 && x < S && y < S && t[y][x] !== ".";
  const each = fn => { for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) fn(x, y); };
  const a = {
    p,
    layer(fn, bare) { t = blank(); fn(a); each((x, y) => { if (t[y][x] !== ".") out[y][x] = t[y][x]; else if (!bare && (on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 1))) out[y][x] = "k"; }); },
    box(x, y, w, h, c) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) p(x + i, y + j, c); },
    oval(cx, cy, rx, ry, c) { each((x, y) => { if (((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1) p(x, y, c); }); },
    poly(c, ...q) { each((x, y) => { let odd = false; for (let i = 0, j = q.length - 1; i < q.length; j = i++) { const [a, b] = q[i], [d, e] = q[j]; if ((b > y) !== (e > y) && x < (d - a) * (y - b) / (e - b) + a) odd = !odd; } if (odd) p(x, y, c); }); },
    line(c, ...q) { for (let i = 1; i < q.length; i++) { const [a, b] = q[i - 1], [d, e] = q[i], n = Math.max(Math.abs(d - a), Math.abs(e - b), 1); for (let k = 0; k <= n; k++) p(a + (d - a) * k / n, b + (e - b) * k / n, c); } },
    art(x, y, ...rows) { rows.forEach((r, j) => [...r].forEach((c, i) => c !== "." && p(x + i, y + j, c))); },
  };
  draw(a);
  return out.map(row => row.map(c => { if (c === ".") return null; if (own[c]) { const hex = own[c]; return hex.length === 1 ? own[hex] : hex; } throw Error("unknown letter " + c); }));
}

const JAW = { idle: 0, on: .6, shout: 1.6, asleep: 0 };
const body = a => a.layer(b => { b.oval(16, 30, 10.5, 5, "d"); b.oval(17, 31, 7, 4, "g"); });
function head(a, face) {
  const jaw = JAW[face];
  a.layer(b => { b.poly("r", [8, 13], [1.6, 11], [4, 15], [.6, 17.4], [4, 19], [2.6, 23], [9, 22]); b.line("o", [7, 15], [4, 13]); b.line("o", [7, 18], [3, 18]); b.line("o", [7, 21], [5, 21]); });
  a.layer(b => b.oval(27.5, 13, 2.8, 3, "g"));
  a.layer(b => {
    b.oval(15.5, 16.5, 9.4, 7.2, "g"); b.oval(19.5, 20 + jaw, 9.4, 5.6 + jaw, "g"); b.oval(11, 13, 3.4, 2.2, "l"); b.oval(12, 22 + jaw, 4, 3, "g");
    for (const [x, y] of [[9, 18], [11, 20], [9, 21], [8, 16]]) b.p(x, y, "d");
    b.line("l", [23, 17], [27, 18]); b.line("d", [12, 26 + 2 * jaw], [26, 25 + 2 * jaw]);
  });
  if (face === "on") a.layer(b => { b.poly("k", [11, 17.6], [29.4, 18], [28, 24.6], [14, 25]); b.poly("p", [13, 19.4], [28, 19.4], [26.8, 23.8], [15, 23.8]); for (let x = 14; x < 28; x += 3) b.box(x, 19, 2, 2, "w"); for (let x = 16; x < 27; x += 3) b.p(x, 23, "w"); b.p(11, 17, "k"); }, true);
  else if (face === "shout") a.layer(b => { b.oval(20.5, 22.6, 8.8, 5.8, "k"); b.oval(20.5, 22.6, 7.6, 4.8, "p"); b.oval(20.5, 25.4, 4.8, 2.4, "r"); b.line("E", [19, 24], [22, 24]); for (const x of [15, 18, 21, 24]) { b.box(x, 18, 2, 2, "w"); b.p(x, 20, "w"); } b.p(16, 26, "w"); b.p(25, 26, "w"); }, true);
  else a.layer(b => { b.poly("k", [12, 19], [28.6, 19], [27, 23.4], [15, 23.4]); for (let x = 14; x < 28; x += 2) { b.p(x, 20, "w"); b.p(x, 21, "w"); } for (let x = 15; x < 27; x += 2) b.p(x, 22, "n"); }, true);
}
function eyes(a, face, { noNear, glass }) {
  const eye = (x, y, r, far) => a.layer(b => {
    if (face === "asleep") { b.oval(x, y, r, r, "g"); b.line("l", [x - 1, y - r + 1], [x + 1, y - r + 1]); b.line("k", [x - r + 1, y + 1], [x + r - 1, y + 1]); return; }
    const idle = face === "idle", wide = idle ? 0 : .4;
    b.oval(x, y, r + wide, r + wide, far && glass ? "U" : idle ? "Z" : "y");
    b.box(x + (far ? 0 : 1), y - (idle ? 0 : 1), 2, idle ? 2 : 3, "k"); if (!idle) b.p(x - 1, y - 1, "w");
    if (idle) { b.box(x - 4, y - 5, 9, 4, "."); for (let i = -4; i < 5; i++) for (let j = -4; j < 0; j++) if ((i / r) ** 2 + (j / r) ** 2 <= 1) b.p(x + i, y + j, j < -1 ? "g" : "d"); }
  });
  eye(25, 13, 3, true); if (!noNear) eye(14, 14, 3.6);
}
const bubble = a => a.layer(b => { b.oval(28, 25, 2.4, 2.4, "U"); b.p(27, 24, "w"); });

// The sheet: cells of 34, the picture in their middle, alike ones once -------------------------------------
const pixels = Buffer.alloc(W * H * 4), known = {}, art = {}; // art[key] = [cell by face]; 0: nothing there
for (let i = 0; i < W * H; i++) pixels.writeUInt32LE(0x00140d24, i * 4); // see-through ink: a shrunk picture gets no bright rim
let cells = 0;
function cell(picture) {
  const text = picture.map(r => r.map(c => c || ".").join("")).join("/"); if (!picture.some(r => r.some(Boolean))) return 0;
  if (known[text]) return known[text];
  const n = known[text] = ++cells, x0 = (n - 1) % PER_ROW * CELL + 1, y0 = Math.floor((n - 1) / PER_ROW) * CELL + 1;
  if (y0 + S > H) throw Error("the sheet is full");
  picture.forEach((r, y) => r.forEach((c, x) => { if (c) pixels.writeUInt32LE((0xff000000 | parseInt(c.slice(1), 16)) >>> 0, ((y0 + y) * W + x0 + x) * 4); }));
  return n;
}
const add = (key, fn) => { const list = FACES.map(f => cell(fn(f))); if (list.some(Boolean)) art[key] = list; };
for (const [id, hex] of Object.entries(COLORS)) {
  add("body:" + id, () => paint(body, {}, hex));
  add("head:" + id, f => paint(a => head(a, f), {}, hex));
  for (const [name, how] of [["plain", {}], ["patch", { noNear: true }], ["glass", { glass: true }]]) add(name + ":" + id, f => paint(a => eyes(a, f, how), {}, hex));
}
for (const p of PARTS) for (const how of ["back", "draw", "front"]) if (p[how]) add([how, p.slot, p.id].join(":"), f => paint(a => p[how](a, f), p.pal));
add("bubble", f => paint(a => f === "asleep" && bubble(a)));

const head18 = Buffer.alloc(18); head18[2] = 2; head18.writeUInt16LE(W, 12); head18.writeUInt16LE(H, 14); head18[16] = 32; head18[17] = 8;
const rows = []; for (let y = H - 1; y >= 0; y--) rows.push(pixels.subarray(y * W * 4, (y + 1) * W * 4)); // the bottom row first
fs.writeFileSync(path.join(ROOT, "Media", "Murlocs.tga"), Buffer.concat([head18, ...rows, Buffer.alloc(8), Buffer.from("TRUEVISION-XFILE.\0", "latin1")]));

const eyesOf = PARTS.filter(p => p.noNear || p.glass).map(p => `  ${p.id} = "${p.noNear ? "patch" : "glass"}",`).join("\n");
const lines = Object.entries(art).map(([key, l]) => `  ["${key}"] = ${l.every(n => n === l[0]) ? l[0] : "{ " + l.join(", ") + " }"},`);
fs.writeFileSync(path.join(ROOT, "UI", "MurlocArt.lua"), `-- Written by docs/murloc/export.js: where the pictures of the murlocs' parts lie in Media/Murlocs.tga. Do not edit.
-- A cell is ${CELL} x ${CELL} with a picture of ${S} x ${S} in its middle, ${PER_ROW} in a row, counted from 1. A number: the same with every
-- face; else { idle, on, shout, asleep }, 0: nothing. UI/MurlocPic.lua lays them over each other.
local _, ns = ...

ns.MurlocArt = { WIDTH = ${W}, HEIGHT = ${H}, CELL = ${CELL}, PER_ROW = ${PER_ROW} }
-- The eyes a part of the slot eyes asks for, where they are not the plain ones.
ns.MurlocArt.EYES = {
${eyesOf}
}
ns.MurlocArt.CELLS = {
${lines.join("\n")}
}
`);
if (process.argv[2]) fs.writeFileSync(process.argv[2], JSON.stringify(PARTS.map(p => [p.slot, p.id, p.name, p.lock || null])));
console.log(cells, "pictures of", PARTS.length, "parts");

// The cove behind my own one: 224 x 91, one pixel in from the top left (UI/Art.lua).
{
  const w = 256, h = 128, px = Buffer.alloc(w * h * 4), hex = c => parseInt(c.slice(1), 16);
  const box = (c, x, y, bw, bh) => { for (let j = Math.max(0, y); j < Math.min(91, y + bh); j++) for (let i = Math.max(0, x); i < Math.min(224, x + bw); i++) px.writeUInt32LE((0xff000000 | hex(c)) >>> 0, ((j + 1) * w + i + 1) * 4); };
  const sweep = (from, to, y, n) => { for (let i = 0; i < n; i++) box(mix(from, to, i / (n - 1)), 0, y + i, 224, 1); };
  sweep("#222047", "#e4859b", 0, 56); sweep("#6295ac", "#15364e", 56, 35);
  for (let i = 0; i < 54; i++) box(i % 3 ? "#d1b3d4" : "#ffe7ad", (i * 97) % 223, (i * i + 17 * i) % 37 + 2, 1, 1);
  for (const [x, y] of [[18, 30], [48, 36], [136, 41], [180, 21], [208, 32]]) { box("#c783a1", x, y, 20, 1); box("#c783a1", x + 5, y - 2, 9, 2); box("#eba0aa", x - 3, y + 1, 17, 1); }
  for (let y = -8; y <= 8; y++) { const r = Math.floor(Math.sqrt(72 - y * y)); box("#ffe5ac", 151 - r, 17 + y, 2 * r + 1, 1); }
  for (let x = 0; x < 224; x += 2) {
    const hill = Math.floor(12 + 4 * Math.sin(x * .17) + 6 * Math.cos(x * .113)), near = Math.floor(6 + 3 * Math.sin(x * .20) + 2 * Math.cos(x * .09));
    box("#75577d", x, 56 - hill, 2, hill); box("#38365c", x, 57 - near, 2, near);
  }
  for (let i = 0; i < 135; i++) { const x = (19 * i + 7 * i * i) % 221, y = 57 + (i * 29) % 34; box(Math.abs(x - 151) < 11 ? "#ffc89a" : i % 2 ? "#79a0b4" : "#406c87", x, y, 2 + i % 8, 1); }
  box("#393253", 60, 34, 7, 17); box("#393253", 59, 45, 9, 6); box("#bd8290", 65, 36, 2, 9); box("#292742", 58, 33, 11, 2); box("#ffd582", 60, 29, 7, 4); box("#fff5c2", 63, 29, 2, 4);
  for (let i = 0; i < 5; i++) box("#392948", 58 + i, 28 - i, 11 - 2 * i, 1);
  for (const [x, y] of [[18, 68], [41, 76], [168, 76], [195, 64]]) { box("#1c2135", x, y, 7, 91 - y); box("#654051", x + 1, y, 2, 91 - y); box("#a36455", x, y, 7, 2); box("#ae7962", x - 1, y + 4, 9, 1); box("#915e51", x - 1, y + 6, 9, 1); }
  const hd = Buffer.from(head18); hd.writeUInt16LE(w, 12); hd.writeUInt16LE(h, 14);
  const out = []; for (let y = h - 1; y >= 0; y--) out.push(px.subarray(y * w * 4, (y + 1) * w * 4));
  fs.writeFileSync(path.join(ROOT, "Media", "Cove.tga"), Buffer.concat([hd, ...out, Buffer.alloc(8), Buffer.from("TRUEVISION-XFILE.\0", "latin1")]));
}
