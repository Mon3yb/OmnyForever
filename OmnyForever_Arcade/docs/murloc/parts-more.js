// More catches from the harbour. The eyes sit at (14,14) and (25,13).
// Leave the middle of the jaw open. Short props are held in front of the side fin.
{
  const stamp = (x, y, ...rows) => a => a.layer(b => b.art(x, y, ...rows));
  const steel = { M: "#91a0b7", H: "#d9efff", S: "#48506d" };
  const sea = { A: "#51eee5", B: "#209bad", C: "#165977" };
  const fire = { R: "#c93732", H: "#ff9060", S: "#722336" };

  part("hat", "toque", "Chef's hat", { pal: steel, draw: stamp(5, 1,
    ".........wwwww........", "...wwww.wwwwwww.wwww..", ".wwwwwwwwwwwwwwwwwwww.",
    "wwwwwwHwwwwwwwwHwwwwww", "wwwwwwHwwwwwwwwHwwwwww", ".HwwwwHwwwHwwwwHwwwwH.",
    "..HHwwHwwwHwwwwHwwHH..", "....MMMMMMMMMMMMMM....", "....wwwwwwwwwwwwww....", "....HHHHHHHHHHHHHH....") });
  part("hat", "wax", "Candle helm", { pal: steel, draw(a) {
    a.layer(b => {
      b.oval(16, 11, 10, 5.3, "S"); b.box(5, 11, 22, 7, ".");
      b.box(6, 9, 21, 2, "M"); b.box(8, 9, 16, 1, "H");
      for (const x of [8, 13, 18, 23]) b.p(x, 10, "S");
    });
    stamp(12, 1, "....o....", "...oo....", "..oyyo...", "...yy....", ".nnkmm...", ".nwwnn...", ".nwnnn...", "nnnnnnmn.", "mmmnmmmmn", "...m....m")(a);
  } });
  part("hat", "cap", "Toadstool", { pal: fire, draw: stamp(3, 1,
    "..........RRRRRR..........", ".......RHHHHRRRnnR........", ".....RHHHHRRRRnnnnRRR.....",
    "....RHnnnRRRRRnnnnRRRR....", "..RRRnnnnnRRRRRnnRRRRRRR..", ".RRRRnnnnnRRRRRRRRRRnnnRR.",
    "RRRRRRnnnRRRRnnRRRRRnnnRRR", "RRRRRRRRRRRRRRRRRRRRRRRRRR", ".SSSSSSSSSSSSSSSSSSSSSSSS.",
    "...nmmnmmnmmnmmnmmnmmnm...", ".......mmnmmnmmnmmnm......") });
  part("hat", "hen", "Broody hen", { lock: "farmer", pal: steel, draw: stamp(4, 1,
    "...............r.r.....", "..............rrrrr....", ".............wwwwww....", "ww..........wwwwwwww...",
    ".www..wwwwwwwwwwwkwwyy.", "..wwwwwwwwwwwwwwwwwwoo.", "..HHwwHHwwwwwwwwwrr....", "...HwwwHHHHHwwwwww.....",
    "....HHwwwwwwwwwwH......", ".......ooHHHHoo........", "......oyo...oyo........") });
  part("hat", "cat", "Cat ears", { lock: "cat", pal: { F: "#393144", T: "#ff999f" }, draw: stamp(5, 1,
    ".F..................F.", ".FF................FF.", ".FsF..............FsF.", ".FTsF............FsTF.",
    ".FTTsF..........FsTTF.", ".FTTTsF........FsTTTF.", ".FTTTTFFFFFFFFFFTTTTF.", ".FsTFFssssssssssFFTsF.",
    ".FFFssFFFFFFFFFFssFFF.", ".FF................FF.", ".F..................F.") });
  part("hat", "ooze", "Pocket ooze", { pal: { A: "#c5fc77", B: "#6ac84a", C: "#3d9945" }, draw: stamp(5, 1,
    "........BBBB..........", "......BAAAABBB........", ".....BAABBBBBBB.......", "....BABBBkkBBBkk......",
    "...BABBBBkkBBBkkB.....", "...BBBBBBBBBBBBBBB....", "..BBBBBBBBBkkkBBBBB...", ".BBBBBBBBBBBBBBBBBBB..",
    "BBBBCCBBBBBBBBBCCBBBBB", "BCCB..CCCCCCCCC..BCCCB", "BB..................BB", ".B..................C.") });
  part("hat", "crab", "King crab", { lock: "allround", pal: fire, draw: stamp(2, 1,
    ".R...R.....w....w.....R...R.", "RrR.RrR...www..www...RrR.RrR", "RrrRrrR...wwk..wwk...RrrRrrR",
    ".RrrrR.....R....R.....RrrrR.", "..RRR...RrrrrrrrrrrR...RRR..", "...RR..RrrHHHHrrrrrrR..RR...",
    "....RRRrrrrrrrrrrrrrrRRR....", ".......RrrrrrSSrrrrrR.......", ".....rrrRRRRRRRRRRRRrrr.....", "....r..r..r......r..r..r....", "......r..............r......") });
  part("hat", "imp", "Imp horns", { lock: "tamer", pal: { A: "#eb80fa", B: "#913dc4", C: "#552272" }, draw: stamp(3, 1,
    "......B............B......", "....BAB............BAB....", "..BAAB..............BAAB..",
    ".BAABB..............BBAAB.", ".BABCB.....G..G.....BCBAB.", ".BABBB....GG..GG....BBBAB.", ".BCBBBCC..AGGGGA..CCBBBCB.",
    "..CBBBBBCCBBBBBBCCBBBBBC..", "...CCBBBBBAABBAABBBBBCC...", ".....CCCBBBGGGBBBCCC......", "........CCC.G.CCC.........") });

  // Preserve the closed lids when a dummy takes over.
  for (const [id, name, lock, mark] of [
    ["smitten", "Heart eyes", null, [".pp.pp.", "prrprrp", "rHrrrrr", ".rrrrr.", "..rrr..", "...r..."]],
    ["lucky", "Starstruck", "par", ["...w...", "..wy...", "wwyyyww", ".yyyyy.", "..yyy..", ".yy.yy."]],
    ["hex", "Hexed", "five", [".vvvvv.", "vvkkkvv", "vkvwvvk", "vkvkkvk", "vvkvvvk", ".vvvvk."]]
  ]) part("eyes", id, name, { lock, pal: { H: "#ffacaf" }, draw(a, face) {
    if (face === "asleep") return;
    for (const [x, y] of [[11, 11], [22, 10]]) stamp(x, y, ...mark)(a);
  } });
  part("eyes", "specs", "Reading specs", { pal: steel, draw: a => a.layer(b => {
    b.line("S", [6, 14], [10, 14]); b.line("H", [18, 13], [21, 13]);
    for (const [x, y] of [[10, 10], [21, 9]]) b.art(x, y, ".HHHHHHH.", "Hw.....HH", "H.w.....M", "H.......M", "M.......M", "M.......M", "M.......M", "MM.....MM", ".MMMMMMM.");
  }, true) });
  part("eyes", "tide", "Tide paint", { pal: sea, draw: a => a.layer(b => {
    b.art(7, 16, ".CA..CA...CB", "CA..CA...CB.", "A..CA...CB..", "..CA...CB...", "......CB....");
    b.art(19, 12, ".C.", "CAC", ".B.", ".C.");
  }, true) });

  const jaw = face => face === "shout" ? 3 : face === "on" ? 1 : 0;
  part("chin", "walrus", "Walrus tusks", { draw: (a, f) => stamp(13, 20 + jaw(f),
    "www.........www", "wwn.........nww", "nwn.........nwn", "nnm.........mnn", "nm...........mn", "n.............n")(a) });
  part("chin", "curl", "Handlebar", { pal: { A: "#7b4126", B: "#4c2731" }, draw: (a, f) => stamp(10, f === "idle" ? 18 : 17,
    "AA......AAA..AAA....A", "B......AAAAA.AAAA...B", "BAA..AAAABBBAABBAAABB", ".BAAAAABB.......BABB.", "..BBBBB..........BB..")(a) });
  part("chin", "slurp", "Tongue out", { pal: { T: "#ff7d98" }, draw: (a, f) => stamp(19, 22 + jaw(f),
    ".pprpp.", "pTTpTTp", "pTTpTTp", "pTTTTTp", ".pTTTp.", "..ppp..")(a) });
  part("chin", "gold", "Gold fangs", { draw: (a, f) => a.layer(b => {
    for (const x of [15, 23]) b.art(x, f === "idle" ? 20 : 19, "ywo", "yyo", "oy.", ".o.");
  }, true) });
  part("chin", "bones", "Fish bones", { draw: (a, f) => stamp(23, 19 + jaw(f),
    "....n.n.n", "..n.n.nn.", "nnnnnnn..", "..m.m.nn.", "....m.m.n")(a) });
  part("chin", "gum", "Bubblegum", { lock: "sport", pal: { H: "#ffb8e4", T: "#f26dbd" }, draw: (a, f) => stamp(23, 19 + jaw(f),
    "..TTTT..", ".THHHTT.", "THwwHTTT", "THwTTTTT", "TTTTTTTT", "TTTTTTTp", ".TTTTTp.", "..pppp..")(a) });

  function shirt(a, base, trim) {
    a.layer(b => { b.poly(base, [4, 32], [7, 26], [25, 26], [29, 32]); trim(b); });
  }
  part("coat", "chef", "Kitchen whites", { pal: steel, draw: a => shirt(a, "w", b => {
    b.box(11, 26, 2, 6, "M"); b.box(10, 26, 15, 2, "r");
    for (const x of [15, 21]) for (const y of [28, 31]) b.box(x, y, 2, 1, "k");
  }) });
  part("coat", "sailor", "Sailor suit", { pal: sea, draw: a => shirt(a, "C", b => {
    b.art(7, 26, "ww..............ww", ".ww............ww", "..ww....rr....ww", "...ww..rrrr..ww", "....ww.rrrr.ww", ".....wwr..rww");
    b.box(5, 30, 5, 1, "A"); b.box(23, 30, 5, 1, "A");
  }) });
  part("coat", "lava", "Molten plate", { lock: "lava", pal: steel, draw(a) {
    shirt(a, "S", b => b.art(13, 28, ".orrro.", "..oyo..", "...y...", "...o..."));
    for (const x of [2, 22]) stamp(x, 25, "...r.r...", "..royor..", ".royyyor.", "rMMMMMMMr", "MSSSSSSSM", "SSSoooSSS", "SSSSrSSSS")(a);
  } });
  part("coat", "pearls", "Pearls", { pal: steel, draw: a => shirt(a, "p", b => {
    for (const [x, y] of [[8, 27], [11, 28], [14, 29], [17, 29], [20, 28], [23, 27]]) b.art(x, y, "ww", "HM");
  }) });
  part("coat", "web", "Web shawl", { lock: "legs", pal: { D: "#46225c" }, draw: a => shirt(a, "D", b => {
    b.art(5, 27, "..v..v...........v..v.", ".vv.v..v.......v..v.vv", "v..vv.v.........v.vv..", "...vvv....rr.....vvv..", "vvvvvv...rrrr....vvvvv");
  }) });
  part("coat", "stripes", "Deck stripes", { draw: a => shirt(a, "n", b => {
    b.box(7, 27, 19, 2, "p"); b.box(5, 31, 23, 1, "p"); b.box(13, 26, 7, 1, "m");
  }) });

  part("extra", "potion", "Mana flask", { pal: { A: "#77ecff", B: "#4279ed", C: "#3545b4" }, front: stamp(1, 21,
    "...bb....", "..nnnn...", "...AA....", "..A..A...", ".Aw..AA..", "AwBBBBAA.", "AwABBBBA.", "AABBBBCA.", ".ABCCCA..", "..AAAA...") });
  part("extra", "spoon", "Soup spoon", { pal: steel, front: a => a.layer(b => {
    b.line("M", [4, 22], [6, 31]); b.line("H", [3, 22], [5, 31]);
    b.art(1, 15, ".HHH.", "HMMMH", "HMSSH", "HMSSH", "HMSSH", "HMMMH", ".HHH.");
  }) });
  part("extra", "key", "Vault key", { lock: "hands", front: stamp(1, 20,
    "..yyy..", ".ywwyo.", "yw...yo", "yy...yo", ".yyoyo.", "..oyo..", "...yo..", "...yooo", "...yo..", "...yooo", "...yo..") });
  part("extra", "fuse", "Short fuse", { lock: "fuse", pal: steel, front: stamp(1, 19,
    ".o.y.....", "oyo......", ".o.n.....", "....n....", "...MMM...", "..SSSSS..", ".SHMSSSS.", "SHMSSSSSS", "SMSSSSSSS", "SSSSSSSSS", ".SSSSSSS.", "..SSSSS..") });
  part("extra", "flag", "White flag", { lock: "sheep", front: a => a.layer(b => {
    b.box(2, 16, 1, 16, "b"); b.p(2, 15, "y");
    b.art(3, 16, "www...w", "wwwwwww", "wnwwwww", "nnwwwwn", "....nn.");
  }) });
  part("extra", "ale", "Foamy mug", { front: stamp(1, 21,
    "...www...", ".wwwwwn..", ".nwwnwn..", ".mooyom..", ".myoyommm", ".myoyom.m", ".myoyom.m", ".myoyommm", ".mbbbbm..", ".nnnnnn..") });
  part("extra", "fork", "Trident", { front: a => a.layer(b => {
    b.box(4, 20, 1, 12, "b"); b.art(1, 12, "...y...", "y..y..y", "y..y..y", "y..y..y", "o..y..o", ".oyyyo.", "...o...", "..oyo..");
  }) });
}
