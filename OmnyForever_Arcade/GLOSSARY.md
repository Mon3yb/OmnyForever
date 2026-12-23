# Arcade

A **Module** of Omny Forever for games against other players who have it. The games for two: **Class Duel** and the **Physics Games** Shove Off, Boomtown Brawl and Tauren Air Hockey, and **Tic-Tac-Toe**. For one: Darkmoon Solitaire.

## Language

**Game**:
One of the kinds of play Arcade offers (Shove Off, Class Duel, ...), a tile in the tab. A **Challenge** names one.
_Avoid_: Mode

**Duel**:
One playing of a Game by two players, from the accepted **Challenge** to its result. The window of the Physics Games calls it a match.
_Avoid_: Fight

**Class Duel**:
The card game: each player has a class and its six **Cards**; played in **Rounds** until one falls or Round 15 is over.

**Physics Game**:
Shove Off, Boomtown Brawl or Tauren Air Hockey: both make a plan, then both clients compute what comes of it, alike to the last digit, and show it.
_Avoid_: Real-time game

**Tic-Tac-Toe**:
The game of three in a row. The players take turns; each mark is a **Round** in which the other player's **Pick** is empty and made by itself.
_Avoid_: TTT, Noughts and Crosses

**Replay**:
The last turn of a Physics Game shown again.

**Arena**:
In Shove Off: one platform with two full teams, played until one team is gone. Two won Arenas win the Duel.
_Avoid_: Round (that is one Pick each)

**Tool**:
In Shove Off: what a player may add to a plan, one per turn, from an open hand. Never takes a piece's move away from its owner and never rolls dice.
_Avoid_: Card, power-up, effect

**Challenge**:
The invitation to a **Duel**, sent to one player; accepted, declined or unanswered.
_Avoid_: Invite request, duel request

**Round**:
Both players make one **Pick**, then both are revealed and resolved together.
In the Physics Games the player reads "turn".
_Avoid_: Turn (in code and for Class Duel: both act at once)

**Pick**:
The card (or, before Round 1, the class) a player chooses for a **Round**; in a Physics Game the whole plan (before Round 1 a random number, half of the seed). Hidden until both are made, unless it is an **Open Pick**.
_Avoid_: Move, play, choice

**Open Pick**:
A **Pick** made first and shown at once, because the player is **Stunned** (or was made to by Vanish). The other player answers after seeing it.
_Avoid_: Revealed pick, forced pick

**Lock** / **Show**:
The two halves of a hidden **Pick** on the wire: the Lock commits to it (a hash), the Show reveals it once both Locks are in.
_Avoid_: Commit, reveal (in UI text: "locked in", "revealed")

**Card Type**:
Attack, Control, Block or Focus. Attack beats Control, Control beats Block, Block beats Attack; Focus builds up but is exposed.
_Avoid_: Kind, category

**Special**:
The one Card per class that can be played once per **Duel**.
_Avoid_: Ultimate, cooldown

**Stunned**:
Hit by a Control: picks openly next Round and cannot be stunned again in it.
_Avoid_: Stun-locked, CC'd

**Called Off**:
A **Duel** that ended without a result (desync, cheat, no response, reload or logout, giving up before Round 1). Not recorded.
_Avoid_: Aborted (in UI text), cancelled

**Practice**:
A **Duel** against the **Training Dummy**, the bot in the own client. Never recorded.
_Avoid_: Training mode, AI game

**Stats**:
The recorded results of real **Duels** (per account): totals, per class, per opponent, the last 20.
_Avoid_: History, ladder, ranking
