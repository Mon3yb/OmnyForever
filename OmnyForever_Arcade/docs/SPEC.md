# Arcade – Spec

Grilled with the user 2026-12-06 (Q1–Q21); look and feel designed with Fable the same day. Terms: [GLOSSARY.md](../GLOSSARY.md); Omny Forever terms (Module, Hub, Module Tab): [root GLOSSARY](../../GLOSSARY.md). UI text English. The throwaway HTML prototype that settled "is this fun?" lives on branch `prototype/klassen-duell`.

## Goal

Play something **against another player who has Omny Forever**: v1 has one game, the **Class Duel**, a 1v1 card duel with simultaneous hidden **Picks** and mind games ("he knows that I block …"). Practice against a bot when nobody is around.

0.2.0 (2026-12-23) makes Arcade a play area with several games: three **Physics Games** and Solitaire, all experimental (see "Physics games" and "Darkmoon Solitaire"). They were tried as HTML prototypes first; the user picked these four.

0.5.0 (2026-12-24) adds rounds for two to five in the group (Group Race, Racing Demon) and the **Options before a game**.

0.6.0 (2026-12-24) turns the Tables of 0.5.0 into the **Game night**: first the group comes together, then it decides what to play, also the games for two. New: the card game **Crazy Murlocs**, looking on at a match, scores of every game and of other players. Two complete designs were made as HTML prototypes (Fable, Opus); the user chose Opus's "Game night" and all its proposals.

0.11.0 (2026-12-26) redoes the Game night and Crazy Murlocs after the first long evening with real players: one window, up to ten players, nothing played for anybody; and fleets placed by hand in Zeppelin Hunt.

0.4.0 "The Midway" (2026-12-23) rebuilds the Module Tab (posters, one big button), makes every window resizable, adds Spider, separate Solitaire saves, a daily that follows the server's clock, and **Solitaire Race**, a game for two in real time. It comes from three proposals (Astra: the look; Opus: seats, one button, the race; Fable: Spider, the saves) and a check of the old daily. One decision was made from them, and where this file differs from a proposal, this file wins.

## Hard constraints (user)

- Every game works with **2 players**.
- **Nothing in the guild chat**, ever. Invisible AddOn messages over GUILD are allowed (the user, 2026-12-25; before that this file ruled them out too), but nothing uses them yet: only whispers and PARTY/RAID.
- **No gold stakes.**

## Class Duel rules

The numbers live in `Core/Rules.lua` (`Rules.CLASSES`, constants) and are the source of truth; the balance test (`tests/bot_spec.lua`) keeps them in shape.

- Two players, **20 health** each. Each picks a **class** first (v1: Warrior, Mage, Rogue, Paladin; the own character's class preselected; hidden until both are ready).
- A class has **six cards**: two **Attacks**, one **Control**, one free **Block**, one **Focus**, one **Special** (once per Duel; it has one of the four types). Cards cost the class's **resource** (Rage, Mana, Energy); the Rogue also has **Combo Points** (0–5). Resources regenerate at the end of every Round (Rage also +1 for each hit dealt or taken).
- Every **Round** both pick one card at the same time, hidden; then both are revealed and resolved:

| mine ↓ / theirs → | Attack | Control | Block | Focus |
|---|---|---|---|---|
| **Attack** | both hit | hits, interrupts | blocked (blocker gets its block bonus) | hits +2 (exposed), their Focus still works |
| **Control** | interrupted | clash, nothing | breaks it: damage **+2 (Guard Break)** + stun (a total Block stops it) | damage + stun, their Focus fizzles |
| **Block** | holds: block bonus | broken (unless total) | nothing | nothing; their Focus works |
| **Focus** | works, takes +2 | fizzles, stunned | works | both work |

- **Stunned** (hit by a Control): next Round you **pick openly first** (the opponent sees your card before picking) and you cannot be stunned again in that Round. The Rogue's Vanish also forces an open Pick (without the immunity).
- **Guard Break** (after the first real Duel, 2026-12-06: blocking every Round paid off): a Control that breaks a Block deals 2 more damage (`Rules.GUARD_BREAK`); the Control cards say "+2 vs Block". A Rogue that keeps breaking a Paladin who blocks every Round wins (test).
- **Enrage** from Round 13: every hit deals 1 more. After **Round 15** more health wins; equal health is a Draw. Both falling in the same Round: the one less deep in the negative wins (equal: Draw).
- Target length 8–12 Rounds: Bot against Bot (2026-12-06, with Guard Break) averages 9.5 Rounds, every class wins 45–54 %, 2.5 % draws.

## Physics games (0.2.0, `Core/Shove.lua`, `Boom.lua`, `Hockey.lua`, `Sim.lua`)

Turn-based with hidden, simultaneous Picks like the Class Duel. Only the Picks go over the wire (at most about 100 bytes); both clients compute the turn from them, 60 steps a second, and show the same frames.

- **Same result on both clients**: only `+ - * /` and `sqrt`, no trigonometry, an own random sequence (seed = the two random numbers of Round 0, so neither player chooses it), positions rounded to 1/1024 between turns. The checksum in every Lock would notice a difference (desync).
- **One interface** (`Core/Games.lua`): Start, CanPlay, Resolve, RevealTime, Serialize, Auto, Open, Concede, NewBot. The Session knows nothing else about a game; Class Duel sits behind the same functions.
- **Pick time** 60 s (hockey 45 s). When it runs out, the plan as drawn so far is the Pick; without one nobody moves (Boomtown: the last aim with a cannonball) and it counts as missed.
- **Shove Off**: Tauren, two Dwarfs, Gnome a side; radius 200, from turn 2 on x0.88 after every turn; a kodo every third turn, announced a turn ahead. Last team standing wins the Arena, two Arenas the Duel; nobody left: the Arena does not count unless one team fell later. Tools: one per turn, both start with the same two, open hands, a new one for each lost piece (at most 4). Rule from the user's feedback on the first prototype: **a tool never takes a piece's move away and never rolls dice**.
- **Boomtown Brawl**: a mirrored island of 160 columns, 100 health, wind -5..5 anew each turn, three kinds of ammo (four when behind). Shots can meet in the air. After 12 turns more health wins.
- **Tauren Air Hockey**: one flick each; afterwards Tauren leave the creases and the chicken runs from the nearest one. Three goals win; after 16 turns the lead, else the next goal.
- **Bots** try 40 to 75 random plans in the real simulation against guesses of the other side (never the real Pick), one plan per step, at most 3 ms a frame. Bot against bot (120 matches each): Shove Off 12 turns, Boomtown 6, hockey 16; seats even (62:58, 58:62, 60:60).

## Tic-Tac-Toe (0.3.0, `Core/TicTacToe.lua`, `UI/BoardTicTacToe.lua`)

The classic on 3×3 fields, one board per Duel. The seed of Round 0 decides who starts (X), so neither player chooses it, and a rematch draws anew.

- **Alternating turns on the same protocol**: each mark is a Round. The game's `Idle(state, seat)` gives the empty Pick (`-`) of the seat whose turn it is not; its Session locks that by itself, without a sound or a timer. The mover's Lock and Show then go out together, so the mark needs one trip each way. Two messages per player and turn, as in the other games. The protocol version stays 2: a 0.2.0 client does not know the game and declines with "version", the other games still work with it.
- **A click is the Pick** (`Board.DIRECT`): pressed and let go on the same free field; no Lock in, no Replay. Until the other client has answered, the own mark shows paler.
- **Pick time** 30 s; then the timer places a mark (centre, corners, edges) and it counts as missed.
- **Bot**: completes a row, stops one, takes a free centre half of the time, else picks at random. It does not see forks, so it can be beaten: a perfect one would never lose.

Since 0.7.0 Tic-Tac-Toe is a side game (next section). Challenge, Practice and the posters of the Game night no longer offer it (`side = true` in `Core/Games.lua`, `Games.Offered`), but it stays in `Games.ORDER`: a Challenge from 0.6.0, a night of an older host and the Stats still know it.

## Hogger's Hooligans (0.12.0, `Core/Battle.lua`, `Hooligans.lua`, `UI/BoardHooligans.lua`, game key `hooligans`)

An autobattler for two on the game window, behind the same interface as the Physics games. Each Round both spend Gold in their Shop and place their Hooligans, hidden; then the two armies fight a Battle that both clients compute alike. The ideas are the genre's (a shop with rerolls, three copies make a stronger one, groups with a bonus); the roster, the numbers and the abilities are Arcade's own. Tried as a throwaway HTML prototype first.

- **Board**: 8 columns by 7 rows; each player owns the 4 columns of their side (Seat 1 left). Bench: 6 places. Army: Round + 1 Hooligans on the board, at most 7.
- **Gold**: 5 a Round, plus 1 for every 5 kept (at most 2). **Shop**: five offers, new every Round; a reroll costs 1 Gold. Chances for a Hooligan of 1 / 2 / 3 Gold: Rounds 1–2 80 / 20 / 0 %, Rounds 3–4 60 / 30 / 10 %, from Round 5 40 / 40 / 20 %. The offers come from the Duel's seed, the Seat, the Round and the number of rerolls, so the other client can check every purchase. Selling gives back what was paid. Three copies of a Hooligan with one Star merge at once into one with two (1.8 times the health and damage), and three with two Stars into one with three (3.2 times; nine copies in all, sold for nine times the cost). The one on the board stays where it stands. There is no fourth Star.
- **Reserve**: one offer can be held, free of charge; it stays through rerolls and into the next Round. 3 Reserves per Duel, one used each time the offer is kept. While one is on, the Reroll button reads "Reroll (1 Gold + 1 Reserve)".
- **The 16 Hooligans** (`Battle.KIND`), by Gang and cost. Alliance (takes less damage): Footman, Rifleman (1), Uther (2), Jaina (3). Horde (hits harder): Grunt, Headhunter (1), Witch Doctor (2), Cairne (3). Scourge (heals on a kill): Ghoul (1), Abomination, Necromancer (2), The Lich King (3). Outlaws (attack faster): Murloc, Harvest Golem (1), Hogger (2), Edwin VanCleef (3). A Gang's bonus is on at 2 and stronger at 4 different Hooligans of it on the board.
- **The Battle** (`Battle.Run`): 10 ticks a second, 30 s at most (then a draw). Every Hooligan goes for the nearest enemy, one field at a time, and attacks in range; abilities that are not always on are set off by Rage. Whole numbers only, no chance.
- **Mirror-fair by construction**: every Hooligan decides on what the tick began with, and all steps, damage, healing and marks (stun, frog, slow) of a tick land together at its end. No rule looks at the Seat: ties go by a Hooligan's place as its own side counts it. So mirrored armies fight the mirrored Battle (a test over 150 random pairs of armies).
- **Life**: 20 each. The loser of a Battle loses 1 plus 1 for every two bought Hooligans the winner has left, rounded up (skeletons, raised Ghouls and the small golem do not count); a draw costs both 2. No Life left loses; both at once or after the last Round (15, an Option): more Life wins, equal is a draw. A **Mok'gora** has no last Round: every Battle costs somebody Life, also one nobody fights, so it ends by itself (bots with 30 Life: 19 Rounds at the most in a test).
- **The Pick is the whole buy phase as text**, `<what was done>/<where everybody stands>`: `1`–`5` bought that offer, `r` rerolled, `A`–`E` put the Reserve on an offer or took it off, `a`–`m` sold the Hooligan with that number; after the slash one character per Hooligan, its field or `-` for the Bench. `CanPlay` replays it against the state and refuses anything else. **At most 100 characters**: looking on sends both Picks of a Round in one message. The board, the bot and `CanPlay` all go through the same draft functions, which refuse what would not fit.
- **Pick time** 30 s. When it runs out, what was bought and placed so far is the Pick; without any, nothing is bought and the army stays.
- **Options**: Life (12, 20, 30), Rounds at most (10, 15, 20 or Mok'gora, on the wire `r0`; the state keeps it as `last`) and time per Round (30, 45, 60 s).
- **Playback**: six frames a tick, as the Physics games have them. Once only two Hooligans are left on the board it is two frames a tick (`Hooligans.FAST`), three times as fast, so a long duel of the last two does not drag. The Battle itself is not touched, and both clients build the same frames.
- **Accepted**: a changed client can work out the other player's Shop from the shared seed. Arcade guards against honest clients only (`Core/Hash.lua`).
- **Bot**: rules of thumb, one purchase or reroll per step: complete a pair, fill a Gang, reroll with 7 Gold or more (twice at most), reserve the copy it cannot pay yet; the most valuable on the board, melee in front, ranged behind.
- **Balance** (a test, 400 Duels of Bot against Bot): every Gang wins 40 to 60 % of the Duels against armies led by another, every Hooligan is in winning armies 37 to 63 % of the time, 10.0 Rounds a Duel, no draws, Seats 199 : 201.
- **Board** (`ns.Boards.hooligans`): both Life totals over the fields with the army limit between them, the Gangs of both armies beside the fields, the Bench and the Shop below. While planning, what is mine stands on my side below my Gangs (Gold, what the next Round brings, the Round, the Reserves left), and what the mouse points at is described on the other side. A Hooligan is its face inside a broad band of its side's colour (green mine, red theirs), whatever its Stars: those are gold suns above it. Before Lock in the board may warn (`Board.Warn`; the game window asks with a card, "Lock in anyway" or "Back", and only boards that have the function are asked): fewer Hooligans on the board than the Round allows, and somebody on the Bench or Gold enough for an offer. The timer's Pick does not ask. Text on the canvas has a dark outline, so labels are light on dark: the "RESERVED" strip is amber letters on a dark strip. Drag to buy, place and sell; a click on an offer buys it to the Bench, a right-click on it or a click on its lower edge reserves it (`Board.Right`: the game window hands a right-click to a board that has this function, the other boards do not). Pointing at a Hooligan shows its Gang, cost, health (a heart), damage (a sword), the time between attacks (a watch) and its ability. While planning, the other half shows the other army as it stood in the last Battle.
- **Icons** are the client's, by their Classic-era names (`Board.FACE`); the heart and the Stars are Arcade's own pictures. `Canvas` got `Image` for those. Every icon name is in the client's icon list (build 1.60.1.71542, `OmnyForever_DingDong/Core/IconData.lua`).
- **Elsewhere**: worth as much XP as a Physics game (25, won 30; `Level.WORTH`); the score of a pair in a Game night is both Life totals (`Duels.Score`); the Stats keep the fewest Rounds of a win.
- The protocol version stays 2: an older client declines the unknown game with "version", the other games keep working.


## Side games (0.8.0, `Core/Five.lua`, `Zeppelins.lua`, `Side.lua`; `UI/SideWindow.lua`, `SideSky.lua`, `Side.lua`; `Wire/Side.lua`)

**Four or Five in a Row**, **Zeppelin Hunt** (0.10.0) and **Tic-Tac-Toe** beside whatever else one does: a move now and then, over days, with anybody who can be whispered to.

- **Rules**: Five in a Row on 9x8, a stone falls to the lowest free field of its column; five **or more** win, a full board is a draw. Who was invited begins, then the starter alternates. A game is a series against one player: "Play again" (one click) for Five in a Row; Tic-Tac-Toe goes on by itself after 3 s. X is whoever invited, on both screens.
- **Options of Five in a Row** (0.10.0, `Setup.lua`, `Five.BOARDS`), set in the panel before the invitation goes out: four or five in a row, on a small, a usual or a large board (four: 6x5, 7x6, 9x8; five: 8x7, 9x8, 11x10). The usual ones are the game of 0.8.0 and its plain text "five"; anything else needs 0.10.0 (`Side.Since`). With four it is called Four in a Row; the scores keep both together, but only five in a row counts for "Fewest stones".
- **Zeppelin Hunt** (0.10.0): four zeppelins (4 + 3 + 3 + 2) in an 8x8 sky; since 0.11.0 they may lie side by side and each player places the own ones. Three shots a turn; who was invited begins. When the one who began has hit all twelve parts, the other still gets one salvo: both done is a draw.
  - **No referee**: a fleet is written in the salt (where each zeppelin lies, plus a secret part). The text of the game is "zeppelins;v2" for that; plain "zeppelins" (0.10.0) is answered with "version", and such a game from the saved data ends. Every message has the **lock** (a hash) on it, so it cannot be moved any more, and once the board is over the salt itself; then the other client reads the fleet from it and checks every answer. An answer that was not true calls the game off, and so does a map lost with the newest saved data; the board counts for nobody. The hash keeps honest players honest, no more.
  - **On the wire** the moves are `<shots>~<answers>~<lock>~<salt>~<has>`: both players' shots in one list, my answers to theirs, and what I have of them, so that each knows when lock and salt have arrived. At most 241 bytes.
  - **A salvo is one move**: it is drafted shot by shot and goes out with the third one; until then a click on a shot takes it back.
  - **The sky** (`UI/SideSky.lua`): first my own fleet: drag a zeppelin to move it, click it to turn it (while it is held: right click or wheel), Shuffle, and Ready, which locks it. Where it cannot lie it is red and goes back. Then theirs. A cross is a hit, a grey dot a miss, "?" a shot not answered yet; a zeppelin that is down goes dark. The strip below has the parts of both fleets; a click on it shows my own sky until somebody shoots.
- **A move** is one click, sent at once, no Undo (after the first test in the game). Only while messages are locked, or after a login until the other client has confirmed the state (`sure`), it waits as a draft (paler); a click elsewhere takes its place.
- **One message** (`SG`, whisper, at most 241 bytes): always the whole game. It is played through the rules; of two states the later board, then the longer list wins, when the other is its beginning; when they part, who did not make that move is right. Said again after 5 s, 30 s and 2 min, then only when something happens: the other is heard or seen online, a lock ends, a loading screen, a login. The protocol version stays 2; a 0.6.0 ignores `SG`.
- **Invitations** wait on both sides, no popup: a line in the chat and a tab. At most 5 waiting, one a minute from the same player and game, 4 games of one's own. *Do not disturb* declines, who is ignored gets no word. A game nobody here knows (lost saved data, a stranger) is only taken up by a click.
- **Ends**: resign the board or close the game (right-click on the tab), or 7 days without a move. A tombstone (30 days, 50 at most) answers whoever still has it.
- **Stats**: a finished board counts once on each side, when both have it.
- **Per character**: `OmnyArcadeDB.side[full name]`. Games of other characters are in the sub-tab, dim: "on Omny Bonk"; an invitation to one of one's own is refused.
- **The board of Five in a Row**: the plate has holes (`Media/Hole.tga`), stones lie and fall behind it. Under the mouse, only when it is my move: the column is a little lighter, my stone hangs above it and slides along, a pale one lies where it would land. A new stone, mine or theirs, falls (0.13 s times the root of the fields) and hops once; not in a fight.
- **The window**: 250 wide (230 to 420), its height follows the board; MEDIUM strata, a tab for each game with icon, sign and dot (green: my move, amber: something waits), "+" opens the sub-tab. A tab never changes by itself. Theirs have a dark middle, so colour is not the only difference. The last move has a white ring, the row that won a gold one. "_" folds it to one line, "x" hides it and never resigns; when the other has moved the line comes back, outside a fight. In a fight it is at 35 % and clicks go through; Alt holds it (a setting, on). Nothing flashes.
- **The sub-tab**: three posters, *Your games*, *Who plays?*, one big button.
- **Everybody one could play with** (`Lobby:People`, `App.People`): the group, friends (also Battle.net, on my side and in this game), who I played before, on request (a setting, off) the guild's roster. Friends who are online are asked by whisper, one in 2 s, each every 10 minutes, only while the sub-tab is open; anybody else only by a click; nothing ever goes to the guild. A name without a surname cannot be whispered to and shows as such. Versions heard are kept (`OmnyArcadeDB.arcade`, 100 players), so who has none of 0.8.0 is known before.
- `/oa side`, `/oa five [name]`, `/oa zeppelins [name]`, `/oa tictactoe [name]`.

## Darkmoon Solitaire (0.2.0, 0.4.0: `Core/Solitaire.lua`, `Spider.lua`, `Book.lua`, `Deals.lua`, `UI/Solitaire*.lua`)

The suits are the Darkmoon suits: Elements, Warlords, Beasts, Portals (1 to 4). The card faces are a setting: **Classic** (hearts, diamonds, spades, clubs; the default; suits 1 and 2 red), Four colours, or the Darkmoon icons. Ivory cards, a violet Darkmoon back. Solo and the daily send nothing; only the daily result goes out (see "Daily").

### Variants and options

- **Klondike**, drawing one card (`k1`) or three (`k3`; the last three waste cards fan out). One **Hearthstone** per game shuffles the face-down cards and the stock (no Undo past it). Hint, Undo, Finish.
- **Spider** with one, two or four suits (`s1`, `s2`, `s4`): two decks on ten columns, a row of ten from the stock (not while a column is empty), a run King to Ace in one suit leaves by itself. Hint, Undo, Hearthstone. Not every Spider deal can be solved.
- Options: which deals (solvable ones; Klondike) and whether safe cards go home by themselves (off) are set before a deal since 0.5.0 (see "Options before a game") and kept with it. How the cards look stands in the tab's Settings (`UI/SolitaireOptions.lua`): **Card faces**, **Show moves and time** (on). Not in: Vegas or points, pass limits, FreeCell.
- **Separate saves**: one each for Klondike, Spider and the daily (`Book` kinds `klondike`, `spider`, `daily`), so starting one never drops another. A save from before 0.4.0 becomes the Klondike save (draw 1), its results those of `k1`.
- **Deals**: `Deals.Free` takes a shipped, solvable Klondike deal (draw 1 from the entries 1001 to 2000, draw 3 from its own list); with "Any" chosen the seed is random.
- **The shipped deals were proven**: each was solved by a program (`make_deals.js`, kept outside the AddOn) and its solution replayed through `Core/Solitaire.lua`, so every deal in `Core/Deals.lua` can be won; the daily's par is the length of that solution. The lists are only ever appended to, because a day's number and the race's number point into them and different versions must deal alike.
- **Window** (`UI/Solitaire.lua`, `SolitaireTable.lua`, `SolitaireRail.lua`): title bar (the variant, "Daily #12" or "Race vs Bob"; moves, time, home; Rules, X), the table below it, the buttons under that: Undo, Hint, Hearthstone, Finish on the left, New deal on the right (Restart in the daily, Stop here in the race; it asks by a second click). The clock runs while the window is open, from the first move to the solution, through Undo and Restart; time with the window closed does not count.

## Module Tab (0.4.0, 0.6.0: `UI/Tab.lua`, `Night.lua`, `Challenge.lua`, `Solo.lua`, `Poster.lua`, `Shelf.lua`, `Panel.lua`, `Opponents.lua`, `Scores.lua`)

Seven sub-tabs, one per question: **Game night | Challenge | Side games | Solo | Scores | Profile | Settings**. The page is the Core's (838x489 in the Hub) and works from that size upwards.

- Challenge and Solo are built alike: **posters** on the left (two-colour sky, skyline, the game's pixel sprite, its name), the **panel** on the right (at least 286 px): caption, title, blurb, Rules (a tooltip), a body, one **big button** that says what a click does, a line below it and at most one second button above it.
- **Game night**: the door to its window, see there. Its button carries a badge: how many are in mine, else who has one.
- **Challenge**: the six games for two (three posters above three; with an odd number the upper line has one less), **Who plays?** (group members with their status, then a name box; nobody is chosen at first), "Challenge Bob", then the options; "Accept Bob", "Cancel (28 s)", "Show the game".
- **Solo**: Klondike, Spider and the Daily as large posters; below them **Practice** against the Training Dummy for each game for two, with the options in the panel. Klondike and Spider: the variants, my results, Play, or "Continue: 17 moves, 9 of 52 home". *Daily*: a gold ticket with the number, its state, par, the time to the next deal and, once solved, the group's results and **Share in chat**.
- **Scores**: see "Scores" below.
- **Profile**: see "Profile and level" below.
- **Settings**: Do not disturb, the strip of the Game night, Sounds, Auto-emotes, Share my scores (on at first), three switches of the side games and how Solitaire's cards look.

## Resizing (0.4.0, `UI/Resize.lua`)

One grip at the lower right of every window; dragging it keeps the top left corner, a right-click gives the default size back. Sizes are saved per account and window in `OmnyArcadeDB.sizes`; positions saved before 0.4.0 stay valid. Core's Edit layout knows the windows (`Resize.Window`) and shows and restores the right place and size at any scale.

- **Solitaire window**: real reflow. Smallest 520x440 (Spider 600x440), default 880x690 but at most 85 % of the screen height, largest the screen. Card sizes depend on the size only and are whole numbers; a long column first pushes its face-down cards together, then the others.
- **Side games window** (0.7.0): only the width is dragged; `fit` gives the height that goes with it, and the place is saved by the top left corner.
- **Game window and Class Duel**: the whole window scales (`SetScale`), 70 to 200 %, default 100 %. The simulation and the board's units do not change.

## Daily (0.4.0, `Core/Daily.lua`)

- **The day is the UTC day of the server's time** (`GetServerTime`, else `time()`), never the local date, so every time zone plays the same deal. Number 1 starts 2026-12-23 00:00 UTC (earlier times count as 1 too). A new deal comes at midnight UTC.
- Rules: Klondike, drawing one card, no Hint, no Hearthstone, no safe-home by itself. Undo and Restart are free; moves and clock run on. **The first solution is the result** (moves first, then time); playing it again is practice and changes nothing.
- The deal is a shipped solvable one (`Deals.Daily(number)`, entries 1 to 1000, after number 1000 the list starts again); **par** is the length of its solution.
- **Own save with its number**: opening the daily drops an unfinished one of another day, so today's always opens, and another open game no longer blocks it (each kind has its own save).
- Results are kept for the last 60 numbers (`daily = { [number] = { moves, secs } }`), not pruned by date arithmetic.
- **Share in chat** (`Daily.Line`) opens the chat box with one line and does not send it: /raid in a raid, /p in a party, else /s; never guild.
- **Compare**: a DAY message (number, moves, seconds) follows the PONG of a player who has solved today's daily (since 0.6.0 only with Share my scores on); the tab shows these once you have solved it yourself.

## Solitaire Race (0.4.0, `Core/Race.lua`, game key `race`)

A game for two in real time behind `Games.Get("race")` with `live = true`, played in the Solitaire window with a rail under the title bar. Challenge like every game; both random numbers of Round 0 choose one deal from the race pool (`Deals.Race`), so it can be solved. 3-2-1, then real time.

- **First with all 52 cards home wins.** After **10 minutes** (`Race.LIMIT`): more cards home, then fewer face down, else a draw. A count is the best so far; Undo and Start over (a second click within 3 s confirms it, as for Restart in the daily) never lower it. No Hearthstone, no Hint; Finish and safe-home are allowed.
- **Stop here** freezes my count; the other wins by passing it; both stopped ends it at once. Both clients need both final states and a confirmation; without them the race is called off on both sides (`unconfirmed`, after 30 to 60 s) and does not count. Surrender or closing the window is a loss. Of the other player you see cards home and cards face down as bars that grow towards the clock, and "stopped"; never cards.
- Nobody is the host. Each client ends with one **final** (solved, time up, done, beaten, gave up) with count and time; a final never changes, so both judge alike (`Race.Judge`). A solver's moves are sent and the other client replays them; a mismatch is called off as "cheat". If both finals are known and my own was never confirmed, the result stands after 20 s.
- **Messages** (after Round 0): `RUN` (my best count and face-down cards, with a hash of the deal; at most one a second, and a sign of life every 10 s), `FIN` (how it ended, count, time, number of parts), `MOV` (a piece of a solver's moves, 200 characters), `GOT` (a final arrived and its moves are right). A final is repeated until confirmed. 60 s of silence: called off.
- The protocol version stays 2: an older client declines the unknown game with "version", the other games keep working.
- **Training Dummy**: plays the same deal at human speed (a move every 1.5 to 2.5 s, overlooks a move 4 times in 10, is done after 80 moves without a better count), so a deal takes about six minutes and it solves two of three; beatable. Not recorded.

## Scores (0.6.0, `Core/Stats.lua`, `Core/Others.lua`; `UI/Scores.lua`, `ScoreTable.lua`, `ScoreOverview.lua`, `ScoreGame.lua`, `ScoreDaily.lua`, `ScorePlayers.lua`)

**What is recorded.** Per game: won, lost, drawn, wins in a row and the best run, last played, and the game's own numbers (`Stats.FIELDS`: a sum, the most or the least of something). A game hands them over by `Detail` (a Duel's in `Session`'s "ended", a round's by `RecordTable`); a new game needs its line in `FIELDS`, and new numbers go to the end of one, because they travel in that order.

- Shove Off, Boomtown Brawl, Class Duel, Tic-Tac-Toe: fewest turns of a win; only with the usual options and not when the other one gave up. Air Hockey: goals, highest win. Solitaire Race (1v1 and group): deals solved, best time, most cards home. Racing Demon: most points, demons emptied. Crazy Murlocs: matches won, most points, Mrgl! forgotten, most cards taken at once.
- The last 20 results over all and the last 10 of each game; a round of a Game night with everybody's place.
- Results from before 0.6.0 are taken over; what was not recorded then shows as "-".
- Practice and rounds with dummies alone never count. Games for two (also those of a Game night) and rounds for everybody have separate totals.

**The view.** A list on the left (Overview, Players, the games, Solitaire's variants, the Daily), the page on the right. No Back button.

- *Overview*: totals, all games, the opponents in games for two.
- *A game* or a *variant*: my numbers in boxes; **Compare**, me and everybody known, the group's members first asked for; a click on a column sorts; "Heard" says how old the numbers are; my last results (Class Duel also has my classes).
- *Daily*: the days on the left, that day's results against par, all dailies all in all. The results of others stay hidden until that daily is solved.
- *Players*: everybody known and a box to look up anybody by name; the chosen one's numbers beside mine, the better one in green. A click on a name in any table leads here, `/oa stats [name]` too.

**How scores travel.** Whispers only, to who asks; the protocol version stays 2, older clients ignore them.

- `VER` follows a PONG: the AddOn's version and `rev`, the time my scores changed last ("-": not shared). While somebody looks at Scores, their client asks (`ASK`) those with a newer rev than it knows: one after another, one every 2 s at most, somebody silent again after 60 s. The answer is `STA` in parts and `DYS` (the dailies), each below 255 bytes, numbers to the base 36.
- The answers are **quiet** (`Comm.Quietly`, see "The Line"): one goes out only when no other message waits and the line has room, so a running game does not notice them. The same player gets one every 20 s at most.
- A `PING` of the same player is answered every 10 s at most, those of players outside the group one in 2 s in all (`Lobby:MayAnswer`): an answer is up to three messages, and a flood of questions must not use up what the own games may send.
- What comes in is checked (known games, possible numbers) and never trusted to be true. Kept are 60 players in `OmnyArcadeDB.others`, the one heard longest ago goes first.
- **Share my scores** off: no answer, no rev, no DAY; others forget what they had with the next VER.

## Profile and level (after 0.6.0, `Core/Level.lua`, `Core/Profile.lua`; `UI/Avatar.lua`, `Gain.lua`, `Profile.lua`; `Wire/Profile.lua`)

**A level says how much somebody has played**, nothing else. It opens frames only: no game, option or normal icon, and no table is ranked by it.

- **XP**, lost or drawn / won: Tic-Tac-Toe 2 / 2; Five in a Row and Zeppelin Hunt 15 / 18; Class Duel, Crazy Murlocs, Racing Demon 20 / 24; Boomtown Brawl, Air Hockey, Shove Off 25 / 30; Solitaire Race (both) 30 / 36. A solved Solitaire or Daily 5. Nothing for Practice and rounds with dummies alone, no limit a day. Nothing for either player when somebody gives up before turn 3 or in the first minute of a race; at a table for who gives up in the first minute, and for everybody if the round ends with that. The result stands in the scores all the same.
- **Levels**: from n to n+1 it takes 50 + 30 (n-1) XP, from 20 on always 620 (5: 380, 10: 1530, 15: 3430, 20: 6080). **Frames**: Plain, Bronze 5, Silver 10, Gold 15, Midway 20; who has not chosen one gets the best.
- **Feats**, each a gold icon and a title: All-Rounder (win each of the games for two but Zeppelin Hunt), Lavaproof (Shove Off in 6 turns or fewer), Short Fuse (Boomtown in 3), Chicken Farmer (50 goals), Five Alive (Five in a Row with 12 stones or fewer), Cat's Game (25 drawn boards of Tic-Tac-Toe), Murloc King (10 rounds won), Mrgl... what? (Mrgl! forgotten 10 times), Demon Tamer (10 demons emptied), Quick Hands (a race's deal in under 4 minutes), Eight Legs (Spider, 4 suits), On Par (a Daily at par or better), Good Sport (50 games lost).
- **All of it is a function of the scores** (`Level.Total`, `Level.Feats`). `xp` is one more number of a game's record, last in its `FIELDS` and `hidden` (`Stats.Shown` leaves it out). For the feats Five in a Row hands over `detail.stones`: my own stones, only for a win on the board (nil when lost or given up).
- **Old results** are credited in full by `Stats.Open`. `stats.xpAt[game] = { w, l, d }` marks the results the XP covers; `stats.v` stays 2. 0.6.0 leaves the mark alone, so games played with it in between are credited on return and nothing counts twice. Dailies ever solved are a number that only grows (`Book.DailiesSolved`), because only 60 results are kept.

**The profile** `OmnyArcadeDB.profile = { icon, title, frame, hideLevel, feats }`: an icon (14 of Arcade, 9 classes, 28 of the game, 13 gold ones), a title out of a list, a frame. The own class at first. A feat once earned stays.

**How it travels.** `PRO|level|icon|title|frame`, a quiet whisper of some 30 bytes, after a PONG, CHAL or ACC of mine or a word about a side game we play (or I have invited to), only to somebody just heard, never while a game runs, to the same player only when changed or ten minutes old. `STA` has the same as `pro:icon.title.frame[.h]`. Icons and titles are keys: a client shows only what is in its own lists, never a text or path from a message. **Share my scores** off: neither goes out. 0.6.0 drops a PRO and skips the additional parts of STA; both are tested against its real Core out of git, as is going back to it.

- Once somebody's scores are here, their level is reckoned from those; numbers that cannot be are capped (XP: every result in full; dailies: one a day; a frame: what the level opens). Players with 0.6.0 show their class and "~" before a reckoned level.
- `OmnyArcadeDB.faces`: the profiles of 100 players, the one heard longest ago goes first.

**Where it shows.** `ns.Avatar.New(parent, size)` is the one drawing: icon, frame, the level from 24 px on. Challenge popup, Who plays?, the seats of the Game night (32 px, a tooltip with the full name), the strip (the host), the tables of the Scores (with a column Level), Players, both sides of the windows for two, every result. A Dummy has a toy.

In the small window of the side games the footer has it ("3 : 1   +18 XP", with a new level "Level 13" instead), and a gold icon just earned is a line in the chat. **A result** elsewhere has one dim line "+30 XP"; the bar, "Level 13" and what comes next only with a new level, a gold icon only when just earned. Then "Open Profile" stands instead of Close.

## Options before a game (0.5.0, `Core/Setup.lua`, `UI/SetupStep.lua`)

The user (2026-12-24): options are to be chosen before a game instead of being changeable all the time, for all games.

- The first click on the big button (Challenge X, Play, New deal) turns the panel into **Set up the game**: a row of two or three choices for each option, the last choice preselected; the button at the same place then starts, Cancel goes back. So two clicks play as the last time. Spider and the daily have nothing to set and start at once; slash commands take the last choice. In a Game night and under Practice the options stand in the panel already, so one click starts.
- Nobody changes an option during a game. Rematch and Play again keep them. The challenger or host decides; the other side reads what differs from the usual in the popup, on the button or in the Game night before saying yes.
- **On the wire** a game is its key, then what differs from the usual, in a fixed order: `hockey` or `hockey;g5;t25`. Read strictly: a text this version could not have written is refused. Clients before 0.5.0 know plain keys only and decline others with "version", so the usual games still work with them; the protocol version stays 2.
- `Games.Get(text)` gives the game with its options put in, so Session, windows and bots need not know about them; its `key` stays plain (Stats).

## Game night (0.6.0, 0.8.0, 0.11.0, `Core/Tables.lua`, `Invites.lua`, `Duels.lua`, `Watch.lua`, `GroupRace.lua`, `Demon.lua`, `Middle.lua`, `Dummies.lua`; `UI/NightWindow.lua`, `NightPlayers.lua`, `NightParts.lua`, `NightBar.lua`, `Night.lua`, `Strip.lua`, `Places.lua`, `Demon.lua`, `DemonTable.lua`; `Wire/Night.lua`)

Two to ten players (five until 0.10), in one group or wherever they are (since 0.8.0), come together **first** and then decide what to play, game after game. The user (2026-12-24): "make a party first, and then decide what to do with it"; games alone go on in parallel, direct Challenges stay separate. In the code a night is a table (`Tables`), as in 0.5.0.

- **Start and join**: anybody starts one without choosing a game. The group gets one line in the chat with a **[Join]** link (none with Do not disturb; **no popup**). One click joins. Whoever is in plays every round without being asked again.
- **One window for the whole evening** (0.11.0; the user, 2026-12-26, after a long real evening: closing, leaving and coming back were different everywhere; tried as an HTML prototype with Astra and Opus first). One bar (`UI/NightBar.lua`) with the tabs **Play**, **Players** and **Tonight**, Rules, Leave and X stands over the lobby and over every window a game of the night has; they all share place and size (`Resize.lua`; the games for two keep their own size).
  - **Play** is the lobby (players, games and the options of the chosen one, three columns that grow downwards), the countdown, the round, or the round others play. **Players**: who is there, and the host's invitations, "Add dummy", "Make host", removing with "Sure?" and who may come. **Tonight**: wins and rounds, and "End the night for everybody" as a small line for the host.
  - **X only closes**, at any time; the seat stays. **Leave** is the same for host and guest. While the window is closed a token of 38 px (`UI/Strip.lua`; a setting switches it off) says what is on; a click opens the window, a right click has Open, Take a break and Leave. A new round opens a closed window by itself (not in combat: after it).
  - The sub-tab is only the door: one button, and the invitations and nights one can go to with "Join".
- **Nothing starts by itself** (0.11.0): the host clicks Play. A new night has the last played game chosen. There is no Ready.
- **Ten seats, five to a game** (`Tables.ROOM`, `Tables:Lineup`): a game for everybody takes the five who have sat longest without a round, dummies last; the others look on and play the round after. Games for two take everybody. A dummy makes room for whoever joins.
- **A called round is fixed**: game, options and seats cannot be changed until it is cancelled; who comes during the call plays the next round.
- **Leaving as host**: "Manage" names who takes over; "End for everyone" is apart and asks, as do removing a player and handing the night over.
- **Invitations** (0.8.0, `Core/Invites.lua`, `Wire/Night.lua`): the host invites any player of the own faction who is online, by the button, by a whole name in the search box or with `/oa invite`; inviting without a night starts one. All by whisper: `INV`, answered with `INR` (got, no, dnd), taken back with `INC`. The invited gets one line in the chat with [Join] (after a fight), the invitation in the sub-tab and the window, no popup. Without an answer it is said three times, 6 s apart; it holds for 10 minutes. Both sides need 0.8.0.
- **What strangers may do with invitations**: a new one a minute each, five kept in all; after a "No" the same player's are refused for 15 minutes; ignored players get no answer, Do not disturb says so. The text shown is made here, never taken from the message.
- **Who may come** (`access`, remembered in `OmnyArcadeDB.nightAccess`): "Group & friends" (the usual: the group hears of the night, a friend's client hears of it when it asks, once a minute) or "Only whom you invite". The host decides at the door (`Tables:Admits`): whoever has no business there is told so (`NIQ`), and whoever was removed stays out until invited again. The id has eight digits, so nobody guesses it.
- **The host** picks the games (a click on a poster, options below them) and starts. The others may **suggest** one: their name stands on its poster. The host can hand the evening over, take seats away and seat Training Dummies ("Add dummy"); the host's client plays them, so a night also works alone, and then nothing is sent and a round starts at once.
- **Before each round a few seconds** to say "Take a break" (none when nobody else could say so); during a round it is "Break after this round". In combat, away (/afk) or in a Challenge a player sits out by itself and is back by itself. Who did nothing for a whole round sits out until "I'm back".
- **Leaving host**: the next seat is host. The same after 35 s of silence (5 s more for each seat further back; a minute more while the host fights, or while I hear nobody else either, for then it may be my own line); an epoch number decides when two think they are it. A higher epoch is believed only of the last host or of somebody with a seat, however long the host was not heard (until 0.6.0 anybody who knew the id could take a quiet night over, also the host's own).
- **What strangers may put on the screen**: a night's message counts only when every name in it can be a character's (letters, bytes from 128 up, an apostrophe, one space, 50 bytes: `Protocol.IsName`) or a dummy's as `AddDummy` makes it, none twice, and a dummy is no host. One night is kept for each host, of others at most 20 (`Tables.KEPT`); the one not heard of for the longest goes first.
- **Games for two** (`Duels.lua`): the round is played in pairs, each an ordinary Duel without a Challenge (`Session:Join`, id `n<round>.<pair>`), counted in the Stats as one. **Play in pairs** (default from four): everybody meets somebody, whoever has met least, and with an odd number the one with the fewest breaks so far has a break. **Winner stays** (default with three): one match, whoever has waited longest plays the winner (after three wins in a row the winner makes room as well), the host starts the next match with a click (it followed by itself until 0.7.0).
- **Looking on** (`Watch.lua`): the players of a match say their revealed Picks to the table (`WAT`), and whoever watches replays them in the same window. A lost one is asked for (`WNT`). Not for Class Duel yet. Nobody watches a hidden Pick before it is revealed.
- **Wins tonight** stand with a crown in the window, and below them every round with its winner (`s.rounds`, the last 20).
- **Messages** go to those with a seat by name (`Comm.Reach`): whispers, or PARTY/RAID where that is cheaper and tells nobody whom it does not concern; never GUILD. Every one is a full state, never a change: a newer one replaces an unsent older one of the same key, a lost one is made good by the next. The night has a `rev` that grows with every change; guests confirm it, and the host says it again every 2 s only to whoever is behind, to all every 10 s. How they go out: see "The Line". Types `NIT`, `NIS`, `NIU`, `NIQ`, `RES`, `WAT`, `WNT`, `TRN`, `PUT`, `MID`, `CRZ`; 0.5.0 had others (`TBL`, `SIT`, `UP`), so a night needs the same version for everybody. Since 0.8.0 `NIT` and `NIS` have more fields and longer ids: a night of 0.8.0 is ignored by 0.6.0 and 0.7.0, and the other way round. Challenges still work.
- **Who is believed**: a new host only when somebody seated says so; how a match for two ended only from its players (from others once those are silent). A client that hung (a loading screen) counts nobody as silent for that time.
- **Fair deal**: the host lays the hash of a secret open, every seat adds a number, the secret comes with the start; the deal is their sum.
- **Group Race**: nobody is the host of it. Every client says where its own seats stand; a Final never changes and is repeated, also on behalf of somebody who went silent, until all have it. Solvers first by time, then more cards home, fewer face down; who gave up or is gone comes last. After the first solution a **last call** (0, 60 or 120 s). Unlike in the race for two a solution is believed, not replayed.
- **Racing Demon**: own deck, demon of 13 (10, 7), four columns, stock by three (or one); four shared piles per player, by suit. One client **keeps the middle** and says it as a whole; a card played stays reserved until the answer (taken, or too late). The keeper's own cards wait 0.15 s, so its player has no head start. After 10 s of silence the first seat still heard takes the middle over with the newest state anybody has. Over with the first empty demon, after 6 min (4, 10), after a minute without a card, or when nobody else is left. Points: own cards in the middle + 2 per card gone from the demon.
- **Somebody goes**: 35 s of silence and a player is out of the round; the rest play on, also without the host.
- **A reload** keeps the seat for 60 s (`OmnyArcadeDB.table`, plain data) and the round; a match for two is called off by it.
- **One thing at a time**: during a round Challenges are declined as busy and Practice is refused. A Duel of one's own in between keeps the seat: it sits out meanwhile.
- **Scores**: won or not first, per game, only when another player took part; not in the totals for two (see "Scores").
- **Tests** (`tests/tables_spec.lua`): up to five clients, each with a real `Line`, on a channel with latency, loss and throttle, whole rounds, with a player, the host or a reload dropping out: all remaining clients end and agree; every card is accounted for. `ARCADE_RUNS=20` runs more of them.

## Crazy Murlocs (0.6.0, `Core/MurlocCards.lua`, `Murlocs.lua`; `UI/MurlocCard.lua`, `MurlocTable.lua`, `Murlocs.lua`)

Since 0.11.0 it does nothing for a player before the time is up. The card game for two to five in a Game night (game key `murlocs`): get rid of your cards by colour, number or sign. Tried as an HTML prototype first; the user chose its Murlocs deck and the round table (2026-12-24).

- **Cards**: 104. Four colours (Fire, Frost, Nature, Arcane), each twice 1 to 9, Sap (the next one misses a turn), Fear (play runs the other way; with two players like Sap) and Murloc Pair (draw two); wild: 4 Polymorph (pick the colour) and 4 Murloc Swarm (pick the colour, draw four).
- **A turn**, 25 s: play a card that fits, or draw, one card after another as far as the option allows, and then play any card that fits, or click END TURN; nothing ends a turn by itself. Cards of a +2 or +4 wait beside the stock until they are taken with a click on it (or answered, where stacking is on), and the turn is over with that. When the time is up the client does what is left, and says so some seconds before.
- **House rules** (0.9.0, options of the host, all off at first; `Setup.lua` packs them into one number on the wire, `;x17`, as the night's message is short of room; only then does everybody need 0.9.0):
  - *Stack +2 and +4*: a draw card is answered with its like (Pair on Pair, Swarm on Swarm), or with any draw card whatever its colour; they add up. (Up to 0.8 "On" was any draw card that fits; a saved "On" becomes "Any".)
  - *Jump in*: whoever holds the twin of the top card (same colour and number or sign, never a wild one) may play it out of turn by clicking it (it lights up; there is no button), and play goes on from there. Not while a call is due.
  - *Cards you may draw* in a turn: no limit (the usual one since 0.11.0), one, up to three, or until one fits.
  - *Swap hands*: a 7 swaps with a player of one's choice, clicked at the table with all backs in sight; with "7 and 1" a 1 also passes all hands on, the way play runs. A last 7 or 1 simply wins. With a single card out of a swap nobody has to call.
  - *Last card* any, or only a number.
- **A jump and the move of whoever is due** may claim the same place in the log. A jump has the greater number, so it counts everywhere and the other move is taken back (its player is told). Nobody can jump in while they have heard no other client for about two signs of life, else an old jump would take back much.
- **Mrgl!** has to be called with one card left: before the last but one card is played, or within 3 s after it; everybody waits for that. Forgotten: two cards.
- **The end**: no cards left. The others rank by what they still hold (numbers as printed, Sap, Fear and Pair 20, wild ones 40). With the option points (100, 200) the winner of a hand gets what the others hold, and after 6 s the next hand begins, until somebody has the points; all of it is one round of the night.
- **Nobody keeps the round.** Everybody has the same seed and the same **log** of moves, and the round is the log replayed. Each move has one author: the client of the seat that is due (also for a call); the host's client plays the dummies. `CRZ|match|have|from|moves`: how many moves I know with a checksum ("q": I quit), and moves from `from` on, two characters each, beginning with the oldest one that somebody still heard has not confirmed. Sent with every own move, when somebody shows that they know less, and every 5 s. An older part of a log longer than a message goes out every 8 s for whoever only watches.
- **Two logs differ** when a player silent for 35 s was played on by the first seat still heard and then comes back with another move at that place. Everywhere the same one wins: the one that finished the round, else the one with the greater number where they part; the moves made for somebody else carry a mark that makes them greater.
- **Away**: two turns missed in a row and the own client plays on like a dummy, until "I am back". **Giving up** takes the seat and its cards out of the round; the others play on, and with one player or only dummies left it is over. Who gave up or had to be played on at the end comes last.
- **Watching** (`m.me` is nil): the log is replayed, nothing is ever sent or played; the window shows everybody around the table and no hand.
- **For the scores** `Murlocs.Detail`: worth of the cards left (a single hand) or points, how often the call was forgotten, the most cards taken at once, turns.
- **Window**: 880x640, at least 620x480, everything measured anew at each size. What cannot be played now is darker, never see-through, because cards overlap. Cards glide for 0.25 s; without a card on its way nothing runs per frame but the window's clock. Left click plays or draws; a wild card asks for the colour, unless it is the last card, a 7 that swaps for the player. The call is a murloc in the middle of the table (0.9.0; a button at the lower right before, which nobody found in time): over the stock before the last but one card when one can be played, larger and blinking in the very middle while the call is due.
- **Dummies** play at once (0.35 s apart, so that a move can be seen). Only while a player holds the twin of the top card and Jump in is on they wait 1.5 s.
- **The log beside the table** (`UI/MurlocLog.lua`) has all moves of the round and can be scrolled. Over the pile stands how many cards have been played; the sum is in the result and under Tonight. Penalty cards fly all at once with a large stamp (`UI/Stamps.lua`: "+12 cards", never the new number in the hand), new cards in the hand are marked.
- **Tests** (`tests/murlocs_spec.lua`): the rules; two to five clients with latency, loss and throttle, a player, the host or both gone, a short and a long reload, a client cut off for a while, giving up, a watcher: all remaining clients end with the same log, every card is accounted for, less than one message a second on average.

## Flow (protocol, `Core/Session.lua`, `Core/Protocol.lua`)

- AddOn messages with prefix `OmnyArcade`, format `<version>|<TYPE>|<fields>` (version 2 since 0.2.0: `CHAL` names the game; a game the client does not know is declined with "version"). What one player whispers another goes out strictly in order (see "The Line"). The version and type come first in every version, so another version is answered with `DEC …|version`; the lobby shows "Other Omny Arcade version".
- **Challenge** (`CHAL`, whisper): the challenger takes seat 1. The challenged gets a popup (Accept / Decline, 30 s, then declined as timeout). Declined at once: already in a Duel or asked by someone else (busy), Do not disturb (dnd), in combat, in an instance; a second Challenge from the same player within 60 s of one that was declined, withdrawn or unanswered ("wait", rematches too). The challenger stops waiting after 35 s (no answer). Withdraw: `CAN`. Both challenging each other at once: the smaller id wins on both sides, one Duel.
- **Commit-reveal** for every hidden Pick (class = Round 0, then each Round): `LOCK` carries a hash of choice + secret salt and a checksum of the Duel so far; once both Locks are in, both `SHOW` choice + salt; each client checks the hash (mismatch or unplayable card: called off as **cheat**) and the checksum (mismatch: called off as **desync**). An open Pick is shown at once; the other side answers after seeing it.
- **Lost messages** (0.4.1): who waits for a Pick says the own `LOCK` (and `SHOW`, and in Round 0 the `ACC`) again: every 3 s when the other's is due at once (both Locks are in, or the start of a game without a class pick), else every 10 s. A `LOCK` or `SHOW` for a Round that is over is answered with the own Pick of it (the last two Rounds are kept), or with the `GG`/`BYE` that ended the Duel; one of an unknown Duel with `BYE left`. A start without a class pick that gets no answer is called off after 35 s. The protocol version stays 2: older clients ignore what they have already.
- Both clients resolve the same Picks with the same Rules (lockstep, no host). The reveal stays **5 s**; a Lock of the next Round arriving during it is kept.
- **Pick timer 30 s** (an open-Pick answer: 30 s from when the open card arrives). While the rules lie over a board game (the first time, or by the Rules button) the own timer of that turn stands still (`Session:Delay`, called by the game window): against the Training Dummy as long as they are open, against a player for 45 s a turn at most, because the other client waits only 60 s beyond the Pick time before it calls the match off. That holds for every game on the game window. No Pick in time: the class's free Block is played (marked AUTO / "(timeout)"); **three in a row** = giving up (afk). Silence beyond 30 s + 60 s grace: called off (noresponse).
- **Surrender** (button, asks first; also closing the window during a Duel): the opponent wins (`GG`). Giving up during the class pick, a reload or logout (`PLAYER_LOGOUT`): **called off** without a result (`BYE`); a Challenge sent is withdrawn, one waiting for an answer declined.
- **Rematch** after the Duel: a new Challenge to the same opponent, within 5 min of the end not declined for Do not disturb, combat or an instance (even after the window was closed); clicking Rematch while theirs waits accepts it; a declined rematch goes back to the result.
- **Practice vs Bot**: the **Training Dummy** is a second Session in the same client on a local line (0.15 s delay), so Practice plays the real protocol. It accepts, picks a class at random and thinks 1–3 s per Pick (`Core/Bot.lua`: rules of thumb + chance; counters an open Pick). Practice is never recorded.

## The Line (after 0.6.0, `Core/Line.lua`, `Adapter/Comm.lua`)

Everything goes out over one `Line` (`ns.Comm.line`), so that later parts can say things to players without a common group. Pure and tested against a fake server; `Comm` holds the client's functions.

- **A lane per receiver**, served in turn: whoever cannot be reached holds nobody else up. The party or raid as a whole is one more lane (`Line.GROUP`).
- `line:Send(to, text)`: goes out once, in order per receiver, at once if it can (a Duel's messages). `line:Cast(names, key, make, opts)`: the newest state per receiver and key; `make(name)` gives the text when it goes out. `opts`: `urgent`, `quiet`, `ttl`, `route`. Urgent goes before normal, that before quiet.
- **Budget**: the group 10 at once, then 1 a second (`Line.BURST`, `Line.RATE`); whispers outside of instances have a bucket of their own (`Line.WHISPER_BURST`, `WHISPER_RATE`), inside they share the group's. Measured on Forever outdoors (2026-12-25, build 71619: 30 whispers at once arrive, but out of order); in an instance it is assumed. Two are kept for what is urgent; quiet ones leave six.
- **Results**: 3 and 8 (throttled): kept, half the rate, doubled again after 30 s without a refusal. 9 or an error: again after 1, 2 and 4 s, then dropped. 11 (locked): everything is kept and no try counts. 12 (offline): casts wait, one-shots and quiet ones are dropped. 5 (no such group): whispers where the names are known. The rest: dropped. 0 means gone, never arrived.
- **Lockdown** (boss fights): `C_ChatInfo.InChatMessagingLockdown` is asked before sending, the event `ADDON_RESTRICTION_STATE_CHANGED` opens the gate again, else a question every second does. Until 0.6.0 a message refused with 11 was lost. A client without these functions works on result 11 alone.
- **Offline**: result 12, or the chat's "No player named ... is currently playing." for a name we have whispered in the last 10 s; only that line is hidden. What went out in the last 10 s waits again. One try a minute, five times, or as soon as they are heard or seen online.
- `line:State(name)`: `here` (heard within a minute), `maybe` (a list shows them online), `locked`, `offline`, `unknown`.
- `line:Route(names, public)`: whether the group's channel saves messages without telling anybody whom it does not concern. They may overtake each other, so a state says how new it is. `line:Reach(names, key, make, public, all)` sends the cheapest way, `line:RoomFor(names, public)` says how many such states may go out now.
- Before a logout `Comm.Flush` lets the last whispers out whatever the budget says.
- **Tests**: `tests/line_spec.lua` (loss, throttle, lockdown, offline, one bad receiver, order), `tests/comm_spec.lua` (clients that lack functions).

## Parts of their own (`Wire/*.lua`)

Loaded after `Main.lua`, one file for each later part (side games, profiles, the night without a group), so that `Main.lua` does not grow with them: `App.OnMessage(type, fn, opts)`, `App.On("login" | "tick" | "logout" | "said", fn)`, `App.AddSetting(def)`, `App.Commands`, `ns.Tab.AddView(def)`. Side games, profiles, levels and the night's invitations are there. Older clients ignore the message types `SG`, `PRO`, `INV`, `INR`, `INC` and `NIQ`. The protocol version stays 2.

## UI (designed with Fable; reworked after the first real Duel)

Feedback 2026-12-06: "not obvious what is happening", block spam. Rework (Fable's Must + Should):
- **Stage middle** says what to do now, big: YOUR TURN (green; "<them> has locked in. Your move."), PICK OPENLY / ANSWER (amber; "<them> plays Evasion. Pick what beats it."), WAITING (dim), with the seconds and the timer bar; at the reveal the keyword, coloured by who won the clash, and the health changes and stuns; at the end VICTORY / DEFEAT / DRAW / CALLED OFF with the reason and Rematch / Close; Surrender asks there (SURRENDER? Yes, surrender / No; before Round 1 it just calls the Duel off).
- **Last Round** on my panel's right side (my panel is 88 high, the window 640×474): the last revealed Round in plain words (`Core/Narrate.lua`: "Your Hammer of Justice breaks Un Ravell's Evasion: 4 damage, Un Ravell is stunned."), my lines green, theirs red; stays until the next reveal. Rules events carry kind, cards, damage and stun for it.
- **Log** grouped by Round ("Round 3 - GUARD BROKEN", then the same plain lines), with a one-line explanation of the game at the top; timeouts said in words.
- **Sides**: me green, the opponent red (panel stripes, slot labels, text). The revealed card that won the clash gets a green frame, the one that lost a red one and fades.
- **Cards**: the footer says what a card beats ("beats Control", "weak to Attack"), a Special shows "1x" (no more tag over the type); against an open card the hand says BEATS IT (green frame) / LOSES TO IT (faded) / no clash. Their locked card shows LOCKED IN on an accent wash, with a sound.
- **Opponent chips**: cost with the resource letter in its colour ("3 E"), the card they played last framed.

Original design:

- **Duel window** 640×438 (scales 70 to 200 % since 0.4.0), movable (position per account), title bar "Class Duel", Round, Surrender, X. Top to bottom: opponent panel (class icon, name, health and resource bars, combo pips, up to 3 chips: STUNNED - OPEN PICK, STUN-IMMUNE, NEXT ATTACK x2, AFK n/3, … USED; their six cards as small chips for reference, dimmed when unaffordable), **stage** (my and their slot: "?", LOCKED, OPEN, the revealed cards; the keyword TRADE / BLOCKED / INTERRUPTED / EXPOSED / GUARD BROKEN / FIZZLED / CLASH / STANDOFF and the health changes) beside the **log** (every Round, mouse wheel), my panel (bars, chips, what to do now, seconds and timer bar), my **hand** (six cards 100×116: type stripe and label, icon, cost, name, text, the reason when unplayable; tooltip with the full card). Before Round 1 four class tiles replace stage and log (Ready button). After the Duel: VICTORY / DEFEAT / DRAW / CALLED OFF, Rounds, health left, the reason, Rematch (Accept rematch, Play again in Practice) and Close.
- Card type colours: Attack red `#E5645A`, Control amber `#E8B64C`, Block steel `#9FB4C8`, Focus blue `#5AA9E6`; the type is always written too.
- **Challenge popup** 260×112, top centre (movable): their icon and title, "Bob challenges you to Shove Off." (the game's name) / "wants a rematch.", Accept / Decline, countdown; a sound.
- **Module Tab**: see "Module Tab" (rebuilt in 0.4.0 and 0.6.0).
- **Game window** (0.2.0, `UI/GameWindow.lua`, 660×596 at 100 %, movable, scales 70 to 200 % since 0.4.0) for all three Physics Games and Tic-Tac-Toe (in code: the board games, `game.board`): title bar (turn and seconds, Rules, Surrender, X), the score, the board 640×470 (`UI/Canvas.lua`: pooled textures, drawn anew every frame), the tools with Replay and Lock in, two lines of text and the timer bar. The rules open by themselves the first time a game is played. Me green, the opponent red, seat 1 always left. A slow motion when a piece teeters on the edge.
- **Sounds** of the Physics Games are sound kits of the client's own Cooldown Manager list (cow, chicken, thud, air horn; `Game.KITS`).
- Violet accent `#B98CF5`. Slash: **`/oa`** (and `/omnyarcade`) because Polestar Arcade (installed) owns `/arcade`: `/oa`, `/oa duel [game] [name]` (or the target; games: shove, boom, hockey, tictactoe, race, cards), `/oa practice [game]`, `/oa solitaire`, `/oa night [game]` (`/oa table` still works), `/oa invite [name]`, `/oa join [name]`, `/oa leave`, `/oa profile`, `/oa show`, `/oa ping [name]` (yourself by default: tests the line), `/oa debug`.

## Data

`OmnyArcadeDB` (per account): `settings = { dnd, strip, sounds, emotes, share }`, `stats = { v, w, l, d, byGame, tables, byClass, byOpponent, recent }` (see "Scores"; results from before 0.2.0 count as Class Duels), `others` (the scores of up to 60 players), `share` (the rev of mine), `profile` and `faces` (see "Profile and level"), `game` (the game chosen under Challenge), `solo` (what is chosen under Solo: `klondike`, `spider`, `daily` or a game for two), `knows` (games whose rules were shown), `setups` (per game the options chosen last), `table` (a seat over a reload, see "Game night"), `solitaire`, positions `duelWindow`, `gameWindow`, `solitaireWindow`, `demonWindow`, `murlocWindow`, `popup`, `strip`, `sideWindow`, and since 0.4.0 `sizes`. Since 0.7.0 `side` (the side games by character: `{ games, gone }`, see `Core/Side.lua`), `sideView` (by character: `{ state, game }` of their window), `sideGame` (chosen in the sub-tab) and `arcade` (versions heard). Since 0.8.0 `nightAccess` ("g", "i") and `invites` (those to me, over a reload). Switches `sideFade`, `sideSounds`, `sideGuild`.

- `sizes[key]` is `{ scale }` for the Duel and game windows or `{ width, height }` for the Solitaire window; nil means the default. In UIParent units, like the positions.
- `solitaire` is kept by `Core/Book.lua` (`v = 2`): `variant` (key), `options = { faces, clock }` (`solvable` and `safe` from before 0.5.0 move to `setups.klondike`), `saves = { [kind] = { variant, game, secs, counted, safe, number } }` (`game` is `Solitaire.Save` or `Spider.Save`, `number` the daily's), `results = { [variant] = { played, won, bestMoves, bestTime } }` and `daily = { [number] = { moves, secs } }` (the first solutions, the 60 newest; the dailies stay out of the variants' results). The old shape (one game, one line of results, a day) is taken over when it loads.

## Platform facts (seen in game 2026-12-06)

- **Names**: Forever characters have a surname. `UnitName(unit)` returns first name and surname (retail: name and realm); whispers and AddOn message senders use "First Surname", and there are no realms (EllesmereUI reads names the same way). Arcade joins them with `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR` (or a space), uses `UnitNameUnmodified` for the player, drops any "-Realm" from senders, compares names without case and writes typed names with capitalised words ("un ravell" → "Un Ravell").
- `RegisterAddonMessagePrefix` returns `0` (success); AddOn whispers and PARTY messages arrive. `C_Timer` timers falling due together do not keep their order: the Practice line has its own ordered queue, and a Show that overtakes its Lock waits for it.
- `SOUNDKIT.IG_QUEST_FAILED` is missing: each sound has fallbacks (`/oa debug` shows the key used).
- The Training Dummy is called `<Training Dummy>`: "Training Dummy" could be a real name on Forever.

## To verify in game (Forever 16001)

- AddOn whispers arrive (`/oa ping` to yourself, then to a friend), also across factions? Message size and the throttle results.
- The Line: `/oa debug` in a dungeon, in a boss fight and after it ("messages open/locked", the results in the log); how many messages the server lets through, whispers and PARTY, outdoors and in a dungeon; the result for somebody offline, and that the "No player named" line is hidden only for ours.
- `/oa debug`: prefix registered, which SOUNDKIT keys exist, `DoEmote`.
- Spell icon paths of the cards and the class icon atlas (`CLASS_ICON_TCOORDS`).
- Card texts fit on 100×116 at the client's font size.
- 0.2.0: round icons (masks) and lines on the board, the frame rate while a turn plays, the sound kits, dragging outside the board, a whole match between two clients (no desync).
- 0.3.0: Tic-Tac-Toe: how the marks look, the click, the wait for the other client, the short names on the six tiles.
- 0.4.0, none of it seen in the client yet:
  - The Module Tab: posters (sprites, sky, skyline, the textures in `Media/`), the panel at 838x489, the group list with a big raid, Edit layout at every scale.
  - Resizing: the grip of each window, the saved size after a reload, a scaled window keeping its corner, Solitaire at its smallest (Spider 600x440), a Spider column of more than about 20 open cards.
  - Solitaire: drag and drop, the card faces, Hint, draw 3, one save per kind after a reload, an old save taken over.
  - The daily: the number changes at midnight UTC and not at local midnight, an unfinished game of yesterday is dropped, Share opens the chat box (raid, party, say), the group's results appear (PONG and DAY).
  - The race between two real clients: the 3-2-1, the bars, a win by 52 home, by time, by "Stop here", surrender, a solver's moves replayed, the message rate under the throttle.
  - That a 0.2 or 0.3 client declines the race with "version" and ignores DAY.
- 0.6.0, Scores, between two real clients: VER after a PONG, the numbers of the group appearing one after another, a look-up by name outside the group, Share my scores off; that nobody's game stutters while somebody looks; saved data from 0.5 taken over.
- 0.6.0, the Game night, between real clients: starting, joining by the button and by the [Join] link in the chat (`EventRegistry`, `SetItemRef`), the five seconds, sitting out in combat and with /afk (`UnitIsAFK`), the host leaving or reloading, a round of 1v1 matches with four, "Winner stays" with three, looking on at a match, the strip; that the group's messages keep up with five clients.
- Profile and level: every one of the 28 game icons and the class icons load; the sprites at 18 px (shrunk, `LINEAR`) and the grey gold icons (`SetDesaturated`); the numbers of the level at UI scales below 1; PRO between two real clients (popup, group, after a Challenge) and with a 0.6.0 client; the XP of old results at the first login; that long names fit beside the icons in the client's font.
- Crazy Murlocs, none of it seen in the client yet: the cards (gradients, outlined numbers, sprites when `SetScale` shows them smaller), cards gliding and their order over each other, hovering an overlapped hand, the murloc sound (kit 416), a round between real clients with the group's throttle, a reload and a player who goes in the middle of a hand.
- 0.7.0, the side games, none of it seen in the client yet: a game between two real clients over a reload, a boss fight and a night offline; the stones at 230 wide (textures of 32 px shrunk), clicks going through in a fight and Alt, dragging the folded line against clicking it, the height following the board; what `C_FriendList` and `C_BattleNet` give as names (with the surname?), `FRIENDLIST_UPDATE`, the guild roster; that asking friends causes no line in the chat.
- 0.10.0, none of it seen in the client yet: a Zeppelin Hunt between two real clients, over a reload and a boss fight; the zeppelins (round ends and beams on each other) at 230 wide; Five in a Row on 11x10 at 230 wide.
- 0.11.0, none of it seen in the client yet: the one window over a whole evening with real players (each game in the same place, the token, a new round opening it, looking on with more than five), Crazy Murlocs with penalties and drawing between real clients, dragging and turning zeppelins, the size of the windows on other UI scales.
- 0.12.0, Hogger's Hooligans. Seen in the client on 2026-12-26 (a Practice Duel, by a screenshot of Round 13): the round faces, the suns of two Stars, the hearts, the army limit, the Gangs beside the fields, the Bench, the Shop's offers with their numbers and Reserve strips, the Reroll button, hint, tip and timer. Not seen yet: the three suns of three Stars; the timer standing still under the rules, also against a real player (45 s); the faster end of a Battle; a Mok'gora and its texts; the Rounds Option in the Setup; dragging and the frame rate while a Battle plays (not reported on); a Pick of 100 characters in one whisper and in one `WAT` when somebody looks on; a whole Duel between two clients (no desync); a pair of a Game night playing it in the night's window; that a 0.11 client declines the Challenge with "version"; the Challenge view with six posters and the Solo view with six Practice posters in one row at 838x489.
- 0.8.0, the Game night across groups, none of it seen in the client yet: an invitation to somebody without a common group and its [Join] link, the same over a reload and in a boss fight; a friend's night in the list; a whole round of each game by whispers, outdoors and with somebody in a dungeon; no "No player named ..." in the chat for somebody offline.
