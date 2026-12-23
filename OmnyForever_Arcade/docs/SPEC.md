# Arcade – Spec

Grilled with the user 2026-12-06 (Q1–Q21); look and feel designed with Fable the same day. Terms: [GLOSSARY.md](../GLOSSARY.md); Omny Forever terms (Module, Hub, Module Tab): [root GLOSSARY](../../GLOSSARY.md). UI text English. The throwaway HTML prototype that settled "is this fun?" lives on branch `prototype/klassen-duell`.

## Goal

Play something **against another player who has Omny Forever**: v1 has one game, the **Class Duel**, a 1v1 card duel with simultaneous hidden **Picks** and mind games ("he knows that I block …"). Practice against a bot when nobody is around.

0.2.0 (2026-12-23) makes Arcade a play area with several games: three **Physics Games** and Solitaire, all experimental (see "Physics games" and "Darkmoon Solitaire"). They were tried as HTML prototypes first; the user picked these four.

## Hard constraints (user)

- Every game works with **2 players**.
- **No guild messages**, ever (neither AddOn messages over GUILD nor chat posts). Only whispers and PARTY/RAID for the lobby.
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

## Darkmoon Solitaire (0.2.0, `Core/Solitaire.lua`, `UI/Solitaire.lua`)

Klondike, one card at a time, suits Elements and Warlords (warm), Beasts and Portals (cold). One **Hearthstone** per game shuffles the face-down cards and the stock (no Undo past it). Deal of the day: the seed is the local date. The running game, the time and the results are in `OmnyArcadeDB.solitaire`; nothing is sent.

## Flow (protocol, `Core/Session.lua`, `Core/Protocol.lua`)

- AddOn messages with prefix `OmnyArcade`, format `<version>|<TYPE>|<fields>` (version 2 since 0.2.0: `CHAL` names the game; a game the client does not know is declined with "version"). Sends go out strictly in order, a throttled one holds back the next. The version and type come first in every version, so another version is answered with `DEC …|version`; the lobby shows "Other Omny Arcade version".
- **Challenge** (`CHAL`, whisper): the challenger takes seat 1. The challenged gets a popup (Accept / Decline, 30 s, then declined as timeout). Declined at once: already in a Duel or asked by someone else (busy), Do not disturb (dnd), in combat, in an instance; a second Challenge from the same player within 60 s of one that was declined, withdrawn or unanswered ("wait", rematches too). The challenger stops waiting after 35 s (no answer). Withdraw: `CAN`. Both challenging each other at once: the smaller id wins on both sides, one Duel.
- **Commit-reveal** for every hidden Pick (class = Round 0, then each Round): `LOCK` carries a hash of choice + secret salt and a checksum of the Duel so far; once both Locks are in, both `SHOW` choice + salt; each client checks the hash (mismatch or unplayable card: called off as **cheat**) and the checksum (mismatch: called off as **desync**). An open Pick is shown at once; the other side answers after seeing it.
- Both clients resolve the same Picks with the same Rules (lockstep, no host). The reveal stays **5 s**; a Lock of the next Round arriving during it is kept.
- **Pick timer 30 s** (an open-Pick answer: 30 s from when the open card arrives). No Pick in time: the class's free Block is played (marked AUTO / "(timeout)"); **three in a row** = giving up (afk). Silence beyond 30 s + 60 s grace: called off (noresponse).
- **Surrender** (button, asks first; also closing the window during a Duel): the opponent wins (`GG`). Giving up during the class pick, a reload or logout (`PLAYER_LOGOUT`): **called off** without a result (`BYE`); a Challenge sent is withdrawn, one waiting for an answer declined.
- **Rematch** after the Duel: a new Challenge to the same opponent, within 5 min of the end not declined for Do not disturb, combat or an instance (even after the window was closed); clicking Rematch while theirs waits accepts it; a declined rematch goes back to the result.
- **Practice vs Bot**: the **Training Dummy** is a second Session in the same client on a local line (0.15 s delay), so Practice plays the real protocol. It accepts, picks a class at random and thinks 1–3 s per Pick (`Core/Bot.lua`: rules of thumb + chance; counters an open Pick). Practice is never recorded.

## UI (designed with Fable; reworked after the first real Duel)

Feedback 2026-12-06: "not obvious what is happening", block spam. Rework (Fable's Must + Should):
- **Stage middle** says what to do now, big: YOUR TURN (green; "<them> has locked in. Your move."), PICK OPENLY / ANSWER (amber; "<them> plays Evasion. Pick what beats it."), WAITING (dim), with the seconds and the timer bar; at the reveal the keyword, coloured by who won the clash, and the health changes and stuns; at the end VICTORY / DEFEAT / DRAW / CALLED OFF with the reason and Rematch / Close; Surrender asks there (SURRENDER? Yes, surrender / No; before Round 1 it just calls the Duel off).
- **Last Round** on my panel's right side (my panel is 88 high, the window 640×468): the last revealed Round in plain words (`Core/Narrate.lua`: "Your Hammer of Justice breaks Un Ravell's Evasion: 4 damage, Un Ravell is stunned."), my lines green, theirs red; stays until the next reveal. Rules events carry kind, cards, damage and stun for it.
- **Log** grouped by Round ("Round 3 - GUARD BROKEN", then the same plain lines), with a one-line explanation of the game at the top; timeouts said in words.
- **Sides**: me green, the opponent red (panel stripes, slot labels, text). The revealed card that won the clash gets a green frame, the one that lost a red one and fades.
- **Cards**: the footer says what a card beats ("beats Control", "weak to Attack"), a Special shows "1x" (no more tag over the type); against an open card the hand says BEATS IT (green frame) / LOSES TO IT (faded) / no clash. Their locked card shows LOCKED IN on an accent wash, with a sound.
- **Opponent chips**: cost with the resource letter in its colour ("3 E"), the card they played last framed.

Original design:

- **Duel window** 640×438, movable (position per account), title bar "Class Duel", Round, Surrender, X. Top to bottom: opponent panel (class icon, name, health and resource bars, combo pips, up to 3 chips: STUNNED - OPEN PICK, STUN-IMMUNE, NEXT ATTACK x2, AFK n/3, … USED; their six cards as small chips for reference, dimmed when unaffordable), **stage** (my and their slot: "?", LOCKED, OPEN, the revealed cards; the keyword TRADE / BLOCKED / INTERRUPTED / EXPOSED / GUARD BROKEN / FIZZLED / CLASH / STANDOFF and the health changes) beside the **log** (every Round, mouse wheel), my panel (bars, chips, what to do now, seconds and timer bar), my **hand** (six cards 100×116: type stripe and label, icon, cost, name, text, the reason when unplayable; tooltip with the full card). Before Round 1 four class tiles replace stage and log (Ready button). After the Duel: VICTORY / DEFEAT / DRAW / CALLED OFF, Rounds, health left, the reason, Rematch (Accept rematch, Play again in Practice) and Close.
- Card type colours: Attack red `#E5645A`, Control amber `#E8B64C`, Block steel `#9FB4C8`, Focus blue `#5AA9E6`; the type is always written too.
- **Challenge popup** 260×96, top centre (movable): "Bob challenges you to Shove Off." (the game's name) / "wants a rematch.", Accept / Decline, countdown; a sound.
- **Module Tab** (fills the Core's page, `OmnyForever.PAGE_W`/`PAGE_H`, 838×489 in the 840×560 Hub; since v0.1.2, before centred at 598×333; two columns of 387 px, 16 px from the edges and 32 px between them; since 0.2.0 a tile per game on top, with short names since the sixth (0.3.0); the chosen one, kept in `OmnyArcadeDB.game`, is what Challenge and Practice start, and Solitaire has its own left column; the Group list shows 13 rows, the mouse wheel over them scrolls a bigger raid; the Stats list 11 rows, the settings below it): Practice vs Bot is the Hub's header button (0.1.3); left a name box + Challenge, the group members with their status (Ready + Challenge button, In a Duel, Do not disturb, Other Omny Arcade version, No Omny Arcade; asked by PARTY/RAID PING when the tab shows, Refresh), the Challenge waiting for an answer (Cancel). Right: Stats (W/L/D, % won, streak; Games | Classes | Opponents | Recent), settings: Do not disturb, Sounds (on), Auto-emotes (off: /cheer on a win, /bow on a loss, plain emotes at the current target, real Duels only). Sounds: a Challenge, a Pick made, the reveal, a stun, win, loss.
- **Game window** (0.2.0, `UI/GameWindow.lua`, 660×596, movable) for all three Physics Games and Tic-Tac-Toe (in code: the board games, `game.board`): title bar (turn and seconds, Rules, Surrender, X), the score, the board 640×470 (`UI/Canvas.lua`: pooled textures, drawn anew every frame), the tools with Replay and Lock in, two lines of text and the timer bar. The rules open by themselves the first time a game is played. Me green, the opponent red, seat 1 always left. A slow motion when a piece teeters on the edge.
- **Sounds** of the Physics Games are sound kits of the client's own Cooldown Manager list (cow, chicken, thud, air horn; `Game.KITS`).
- Violet accent `#B98CF5`. Slash: **`/oa`** (and `/omnyarcade`) because Polestar Arcade (installed) owns `/arcade`: `/oa`, `/oa duel [game] [name]` (or the target; games: shove, boom, hockey, tictactoe, cards), `/oa practice [game]`, `/oa solitaire`, `/oa show`, `/oa ping [name]` (yourself by default: tests the line), `/oa debug`.

## Data

`OmnyArcadeDB` (per account): `settings = { dnd, sounds, emotes }`, `stats = { w, l, d, byGame, byClass, byOpponent, recent (20) }` (results from before 0.2.0 count as Class Duels), `game`, `duelGame` (the chosen tile), `knows` (games whose rules were shown), `solitaire`, positions `duelWindow`, `gameWindow`, `solitaireWindow`, `popup`.

## Platform facts (seen in game 2026-12-06)

- **Names**: Forever characters have a surname. `UnitName(unit)` returns first name and surname (retail: name and realm); whispers and AddOn message senders use "First Surname", and there are no realms (EllesmereUI reads names the same way). Arcade joins them with `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR` (or a space), uses `UnitNameUnmodified` for the player, drops any "-Realm" from senders, compares names without case and writes typed names with capitalised words ("un ravell" → "Un Ravell").
- `RegisterAddonMessagePrefix` returns `0` (success); AddOn whispers and PARTY messages arrive. `C_Timer` timers falling due together do not keep their order: the Practice line has its own ordered queue, and a Show that overtakes its Lock waits for it.
- `SOUNDKIT.IG_QUEST_FAILED` is missing: each sound has fallbacks (`/oa debug` shows the key used).
- The Training Dummy is called `<Training Dummy>`: "Training Dummy" could be a real name on Forever.

## To verify in game (Forever 16001)

- AddOn whispers arrive (`/oa ping` to yourself, then to a friend), also across factions? Message size and the throttle results (3/8/9 are retried).
- `/oa debug`: prefix registered, which SOUNDKIT keys exist, `DoEmote`.
- Spell icon paths of the cards and the class icon atlas (`CLASS_ICON_TCOORDS`).
- Card texts fit on 100×116 at the client's font size.
- 0.2.0: round icons (masks) and lines on the board, the frame rate while a turn plays, the sound kits, dragging outside the board, a whole match between two clients (no desync).
- 0.3.0: Tic-Tac-Toe: how the marks look, the click, the wait for the other client, the short names on the six tiles.
