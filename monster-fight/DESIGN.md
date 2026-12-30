# Monster Fight: design

A dice duel between two monsters. They fight each other and pull two shared indicators towards their own edges of the board.

Items marked **[new]** are Claude's suggestions, accepted as a starting point. Everything else was decided by the user. Card prices and the handicap were set by computer-against-computer simulation (section 9). The simulation suggested 11 and 12 HP; the user then made HP a choice on the start screen.

## 1. Goal

A player wins at once when either happens:

- the opponent drops to 0 HP,
- the red **or** the blue indicator reaches the player's own edge.

With the rules below, a knockout is usually the faster win. The tracks are a slower threat that cannot be ignored forever.

## 2. Components

- 2 monsters with similar but not equal HP: the players choose Basic HP from 7 to 13 on the start screen, 10 by default. Wawel Dragon has the Basic HP, Donkey Monkey 1 more. Healing never goes above the starting HP **[new]**.
- 2 tracks of 15 fields, one with the red indicator and one with the blue. Both indicators start on field 8, 7 steps from each edge.
- Player 1 owns the edge at field 1, player 2 the edge at field 15 **[new]**. Both indicators are shared: each player pulls them towards their own edge.
- 6 red dice, used every turn.
- 2 white dice, used only when a power or a card grants them. They have the same faces as the red ones **[new]**.
- A deck of cards bought with energy.

## 3. Dice

| Face | Effect |
|---|---|
| Attack | 1 damage per die **[new]** |
| Heal | 1 HP per die **[new]** |
| Red indicator | Moves the red indicator, see below |
| Blue indicator | Moves the blue indicator, see below |
| Energy | 1 energy per die **[new]**, kept between turns |
| S | The monster's special power |

An indicator moves only when at least 3 dice show its colour:

| Matching dice | 1-2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| Fields moved | 0 | 1 | 2 | 3 | 4 | 5 | 6 |

The 7 and 8 columns need white dice and continue the same pattern **[new]**.

## 4. Turn

The details in this section are **[new]**.

1. **Toss** all available dice.
2. **Re-toss** up to 2 times. Before each re-toss the player selects the dice to exchange; the others stay. Any die can be exchanged later.
3. **Resolve** the dice in this order: S, red indicator, blue indicator, heal, attack, energy. Indicators move towards the active player's edge.
4. **Buy cards**, as many as the player can pay for, or pay 1 energy to replace all three face-up cards.
5. The turn passes to the opponent, unless the player has an extra turn.

The first player has one re-toss fewer on the first turn of the game, and the second player starts with 1 energy.

Victory is checked after every single change of HP or indicator position, so the first condition met decides the game.

## 5. Monsters

There are 6 monsters. Any two of them can fight, but not two of the same kind.

### Wawel Dragon

HP: Basic HP. With 2 or more S, he can move an indicator of his choice by 1 field towards his edge. This works once per turn, however many S he has **[new]**.

Style: creeps along the tracks reliably and still has dice left to fight.

### Donkey Monkey

HP: Basic HP + 1, one more than the Dragon, because the power pays off only a turn later. Donkey Monkey exchanges S for a bonus on the **next** turn. The bonuses add up as the number of S grows **[new]**:

| S | Extra tosses | White dice |
|---|---|---|
| 0-2 | 0 | 0 |
| 3 | 1 | 0 |
| 4 | 1 | 1 |
| 5 | 1 | 2 |
| 6 or more | 2 | 2 |

The bonus lasts for that one turn only, whether or not it is used. An extra turn counts as the next turn **[new]**.

Style: gives up dice now for one much bigger turn later.

### The other four

The user approved these four from Claude's proposal.

| Monster | HP | S power |
|---|---|---|
| Basilisk | Basic + 2 | 2 S: the opponent has 1 re-toss fewer next turn. 4 S: 2 fewer. The first toss always stays, and gazes do not add up |
| Golden Duck | Basic - 2 | 2 S: the first card bought this turn costs 2 less. 4 S: 4 less, but never below 0 |
| Bat Cat | Basic - 1 | Every 2 S: the opponent loses 1 HP and Bat Cat heals 1. A Shield blocks the damage, not the healing |
| Mole Troll | Basic + 3 | 2 S: a free trap on any allowed field. 4 S: two traps |

One round robin of 600 games per pair, with Basic HP 10, gave these shares of won games: Mole Troll 62%, Basilisk 59%, Bat Cat 57%, Donkey Monkey 49%, Wawel Dragon 43%, Golden Duck 32%.

## 6. Cards

### Getting cards

This section is **[new]**.

- Three cards lie face up, shared by both players. There are no hidden hands.
- A bought card works at once. Its place is refilled from the deck immediately, and the new card can also be bought in the same turn.
- For 1 energy, the player can replace all three face-up cards. This can be repeated while there is energy. Without it, three cards that nobody can buy, such as Break and Theft when there are no permanent cards, would block buying for good.
- Used immediate cards and lost permanent cards go to the discard pile. When the deck is empty, the discard pile is shuffled into a new deck.
- A card that would have no effect cannot be bought, for example stealing when the opponent has no permanent card.
- A player can have only one of each permanent card.

### Immediate cards

| Card | Cost | Copies | Effect |
|---|---|---|---|
| Trap | 1 | 3 | Set on a chosen field of a chosen track, see below |
| Blow | 3 | 2 | The opponent loses 2 HP |
| Blue pull | 2 | 2 | Moves the blue indicator 1 field towards the player's edge |
| Red pull **[new]** | 2 | 2 | Moves the red indicator 1 field towards the player's edge |
| Break | 3 | 2 | The opponent discards one permanent card, chosen by the player |
| Extra turn | 6 | 2 | The player takes another turn after this one |
| Theft | 5 | 2 | The player takes one permanent card from the opponent |

### Permanent cards

| Card | Cost | Copies | Effect |
|---|---|---|---|
| Shield | 2 | 2 | Ignores the first hit, then is discarded |
| Extra die | 3 | 2 | One more white die every turn |
| Claws | 4 | 2 | +1 attack every turn |

That makes 21 cards. The card names, the prices and the numbers of copies are **[new]**.

### Details

These are **[new]**.

- **Trap:** triggers when the indicator of that track lands on the field or passes it, whoever moved it. The opponent of the player who set it loses 1 HP, and the trap is removed. A trap cannot be set on an edge field, on the field where the indicator stands, or on a field that already has a trap. Both players see all traps.
- **Extra turn:** cannot be bought during an extra turn.
- **Theft:** cannot take a card the player already has.
- **Shield:** blocks all damage from one turn's attack dice (Claws included) or from one Blow. It does not block traps.
- **Extra die:** there are only 2 white dice, so this card and Donkey Monkey's bonus never give more than 2 together.
- **Claws:** adds 1 damage once per turn, not once per re-toss, even when no die shows an attack.

### How the prices were set

One energy costs one die, the same as 1 damage or 1 HP, so 1 energy is worth about 1 HP. A turn spent entirely on energy gives about 2.5 energy; a normal turn gives 1 or 2. The first prices came from that estimate. The simulation then showed that Extra turn was far too cheap, while Shield and the pulls were never bought, so the prices were corrected.

## 7. Numbers to keep in mind

These are for 6 dice and 3 tosses, when the player chases a single face:

| | Value |
|---|---|
| Chance that one die ends on the chosen face | 42% |
| Average number of matching dice | 2.5 |
| Chance of 3 or more matching dice | 50% |
| Average fields per turn from chasing one colour | 0.8 |
| Average fields per turn from the Dragon's S | 0.8 |
| Turns to win on a track, unopposed | about 9 |
| Turns to deal 10 damage, unopposed | about 4 |

## 8. Players

The start screen offers a game against the computer or two players on one screen. The first choice is the player's own monster, the second is the opponent's: chosen, or random. In a two-player game, player 2 makes the second choice. Who starts, and on which side, is random **[new]**.

## 9. Technical plan

This section is **[new]**.

- Phaser 3.55.2, plain JavaScript, started from `index.html`.
- The rules are separate from the graphics, so that they can be tested and simulated without Phaser.
- Every monster is its own class with a common parent. Every card is its own class too.
- The random generator is passed in, so that tests can repeat a game exactly.

### Steps

Each step is coded only when the user says so.

1. **Rules:** dice, tracks, turn, two monsters, victory, with rule checks in `test.html`.
2. **Cards:** deck, face-up cards, all ten cards, with rule checks.
3. **Computer player and simulation:** thousands of computer-only games to set HP, prices and the first player's handicap.
4. **Board:** tracks, dice, monsters, HP, energy and cards on screen; human against computer.
5. **Presentation:** monster pictures, animations, sounds, title screen with monster choice.
6. **Two players on one screen**, then the other four monsters.

### Simulation

`simulate.html` plays 4000 games between two computer players. With 11 and 12 HP and the prices above, but before the second player's 1 energy was added, the Dragon won 48% of games, the first player 55%, 20% of games ended on a track, and a game took 10.7 turns per player. In a separate run with 10 and 11 HP, the extra energy lowered the first player's share to about 50%.

Targets:

- Each monster wins 45-55% of games against the other.
- The first player wins 45-55% of games.
- At least one game in five ends on a track.
- An average game lasts 6-10 turns per player.
- Every card is bought regularly, and no card decides most of the games.
