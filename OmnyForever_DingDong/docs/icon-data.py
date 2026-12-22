"""Writes Core/IconData.lua: every icon an item or a spell of WoW: Forever uses,
with the names of some of them, for the icon picker's search.

    python docs/icon-data.py <folder with the CSVs>      (from the Module folder)

The CSVs are the client's own tables, exported by wago.tools:
    https://wago.tools/db2/<Table>/csv?build=<BUILD>
for ManifestInterfaceData, Item, ItemSparse, SpellMisc and SpellName, saved as <Table>.csv.
"""
import collections, csv, os, re, sys

BUILD = "1.60.1.71542"
ITEMS, SPELLS, WORDS = 4, 3, 30  # names, and further words of the other names, kept per icon at most
JUNK = re.compile(r"DNT|\bTEST|\(OLD|NYI|zz|^OLD|UNUSED|DEPRECATED|^S0\d -|\bPH\b|QA|_|\bDND\b|Monster -|Placeholder"
                  r"|Trigger|Dummy|Visual|Cosmetic|\bUnused|[;|\]\[]", re.I)


def rows(table):
    with open(os.path.join(sys.argv[1], table + ".csv"), encoding="utf8") as f:
        yield from csv.DictReader(f)


def words(name):
    return {w for w in re.findall(r"[a-z0-9']+", name.lower()) if len(w) > 2}


STOP = {"the", "and", "for", "with", "from"}

files = {}
for r in rows("ManifestInterfaceData"):
    if r["FilePath"].lower().rstrip("\\") == "interface\\icons":
        name = re.sub(r"\.(blp|tga)$", "", r["FileName"], flags=re.I)
        if re.fullmatch(r"[A-Za-z0-9_\-]+", name) and name.upper() != "TEMP":
            files[int(r["ID"])] = name

used = collections.defaultdict(lambda: ([], []))  # file ID -> item names, spell names (oldest first)
items = {r["ID"]: r["Display_lang"] for r in rows("ItemSparse")}
for r in sorted(rows("Item"), key=lambda r: int(r["ID"])):
    if items.get(r["ID"]):
        used[int(r["IconFileDataID"])][0].append(items[r["ID"]])
spells = {r["ID"]: r["Name_lang"] for r in rows("SpellName")}
for r in sorted(rows("SpellMisc"), key=lambda r: int(r["SpellID"])):
    if spells.get(r["SpellID"]):
        used[int(r["SpellIconFileDataID"])][1].append(spells[r["SpellID"]])

lines, dupes = [], set()
for file, name in sorted(files.items(), key=lambda x: x[1].lower()):
    if file not in used or name.lower() in dupes:
        continue
    dupes.add(name.lower())
    known, kept = words(name.replace("_", " ")), []
    for names, most in zip(used[file], (ITEMS, SPELLS)):
        n = 0
        for label in names:
            # Only a name that adds a word to search for.
            if n < most and not JUNK.search(label) and not words(label) <= known:
                known |= words(label)
                kept.append(label)
                n += 1
    # The other names' words, the most used first: "transmute" for Trade_Alchemy.
    count = collections.Counter(w for names in used[file] for label in set(names) if not JUNK.search(label)
                                for w in words(label) - known - STOP)
    more = [w for w, _ in sorted(count.items(), key=lambda x: (-x[1], x[0]))[:WORDS]]
    lines.append(name + "|" + "; ".join(kept) + "|" + " ".join(more))

with open("Core/IconData.lua", "w", encoding="utf8", newline="\n") as out:
    out.write("-- DingDong: the icons items and spells of the client use, one per line:\n"
              "-- file name|names of some of them|words of the others. Written by docs/icon-data.py from the\n"
              "-- client's data (build %s); do not edit. Core/Icons.lua reads it.\n"
              "local _, ns = ...\nns.IconData = [==[\n%s\n]==]\n" % (BUILD, "\n".join(lines)))
print(len(lines), "icons")
