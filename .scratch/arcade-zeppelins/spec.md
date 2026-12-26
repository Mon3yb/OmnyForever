# Arcade 0.10.0: Zeppelin Hunt, and options for Four or Five in a Row

Prototype: `../arcade-next/side-games.html` (Zeppelin Hunt), `../arcade-next/five.html` (the window),
`side-games.md` (the protocol and what changes), `DECISIONS.md`.

## 1 Zeppelin Hunt, a third side game

A side game for two (Core/Side.lua, UI/SideWindow.lua), 8x8, a fleet of 4 + 3 + 3 + 2 = 12 cells, three
shots a turn. Whoever was invited begins. The first player who has hit all twelve does not win at once:
the other one gets one last salvo, and both complete is a draw.

### Honest without a referee
Nobody may see the other's map, and nobody may move it once the shooting starts. The fleet is **drawn
from a salt**: `Zeppelins.Fleet(salt)` is pure, so the map is fixed the moment the salt is. Every message
carries `Hash.Of(salt)` as the **lock**; once the game is over the salt itself goes out, and the other
client draws the same fleet, checks the lock and every answer it was given. A map that does not fit the
lock, or one answer that was wrong, calls the game off ("cheat") without a result.

### One list of shots
Both players' shots stand in **one list**, as in Five in a Row: three of mine, three of theirs. Whose
shot number n was follows from the list (`Five.Mover`), so Side.lua's merge keeps working as it is.
What the list does not say is what a shot hit: only the one who was shot at knows that.
- Every message carries, besides the shots, the sender's **answers to the receiver's shots**, one
  letter each (`m` miss, `h` hit, `s` sunk), packed three to a character.
- My answers to their shots I work out myself, from my own fleet. Their answers to mine I keep as
  `told`. While the answer to my last salvo is not there yet, those fields stand as "?" and the board
  is not over, whatever I think I hit.

### Before the first shot
The fleet is drawn when the game begins here (invite or accept) and can be shuffled until **Ready**:
until then the lock is "-" and nobody shoots. The board shows my own map meanwhile, with Shuffle and
Ready. Clicking the strip below the board turns to my own map at any time and back.
Zeppelins never lie side by side, so hits side by side are one zeppelin and the answers alone say which are down.

### On the wire
The message stays `SG` with its seven fields (an older client reads the game it does not know and
answers "version", as it does today). Field 5 carries `<shots>~<answers>~<lock>~<salt>~<has>`;
a shot is one base-64 character, as the board has exactly 64 fields. Worst case (both shoot every
field): 241 bytes for the whole message, below its 255. `<has>` is what the sender has of the receiver (the first
four signs of the lock, "+" when the salt is there): without it a lost lock left both waiting for each other.

## 2 Four or Five in a Row: options before the game

Two options (Core/Setup.lua), set in the step the Challenge view already uses (UI/SetupStep.lua) before
the invitation goes out, and read by the invited one before they accept:
- **In a row**: 4 or 5 (usually 5).
- **Board**: small, normal, large; what that is follows from the row:
  4 in a row 6x5, 7x6 (Connect Four), 9x8; 5 in a row 8x7, 9x8, 11x10. Usually normal.

The usual values are what the game does today (9x8, five in a row), so the plain text "five" still
means the same thing on the wire. With four in a row the game is called **Four in a Row** everywhere:
the tab, the window, the panel, the chat.

## Not in this slice
- No bot to practise against (no side game has one).
- Turncoats, Land Grab, Pearl Dive (the user said no).
