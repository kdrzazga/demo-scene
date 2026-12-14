# VAMPIRE: rulebook

Draft 1. A board game for one vampire against three vampire hunters, one of them van Helsing.

Rules marked **[new]** were added while writing this rulebook, to close a gap. They have not been discussed or tested.

## 1. Goal

**The vampire wins** as soon as he has turned 6 cities, or if he is still alive after 10 days.

**The hunters win** as soon as the vampire is dead. If he dies in the same clash as a hunter falls, the hunters still win.

## 2. Characters

| | Hunters | Vampire |
|---|---|---|
| Number | 3 | 1 |
| HP | 10, 11 and 12 | 45 |
| Regeneration | 1 HP | 4 HP |
| Position | Open | Secret, kept on his own map |

**Regeneration** happens once per day, at dawn, and is 10% of maximum HP rounded down. Anyone who fought since the previous dawn gets nothing. HP never rises above the maximum.

**A hunter at 0 HP** leaves the fight and spends 6 turns in hospital in that city. The hunter then returns there with 6 HP.

**A hunter in hospital or in jail** is out of play: they can't move, fight or be attacked, and don't stop the vampire from feeding in that city. They can still regenerate. **[new]**

## 3. Setup

1. Put the hunters in Vienna, Bucharest and Lviv.
2. Each hunter takes the six basic chips and one weapon: knife, sword, pike or axe.
3. The vampire takes his nine chips and secretly chooses a city at least 3 roads from every hunter.

The game starts with the first day turn.

## 4. Time

The game lasts 10 days. Each day has 3 day turns, then 3 night turns, so there are 60 turns in all.

**Each turn:**

1. The vampire may start a plot (section 9). **[new]**
2. The vampire moves, feeds or stays, in secret.
3. If he entered a hunter's city, they fight at once. Hunters in that fight don't move this turn.
4. The other hunters move, openly.
5. If a hunter ended a move in the vampire's city, they fight.
6. Hunters check for fresh trails (section 6).

**At dawn, after the third night turn:**

1. Hunters learn about victims and rumours (section 6).
2. Everyone entitled to it regenerates.

**After every 5th turn** the vampire gains a servant (section 10).

## 5. Movement and feeding

| | Day turn | Night turn |
|---|---|---|
| **Hunter** | Up to 2 roads, or 1 railway line | Up to 1 road |
| **Vampire** | Sleeps, can't move | 1st: up to 2 roads, as a bat. 2nd and 3rd: up to 1 road |

- Passing through a city has no effect. Only the city where a move ends counts.
- Only hunters use railways, and only by day.
- A hunter may swap their weapon for another at the end of a move in any city. **[new]**

**Feeding** turns the city the vampire is in.

- It replaces his move for that night turn.
- He can feed once per night, and never by day.
- He can't feed in a city with a hunter, or in a city he has already turned.
- A turned city stays turned for the rest of the game.

## 6. Tracking

| Clue | When | What the hunters learn |
|---|---|---|
| **Victim found** | At dawn, if he fed that night | The city, and which turn he fed |
| **Rumours** | Every dawn | Which of the 5 regions he is in |
| **Fresh trail** | A hunter ends a move in a city where he was within the last 6 turns | How many turns ago he was last there |

## 7. Fights

A fight starts when a hunter and the vampire are in the same city at the end of a move. Every hunter in that city takes part. A fight lasts up to **three clashes**.

**Each clash:**

1. Each hunter secretly chooses one chip.
2. The vampire secretly chooses one chip and its targets.
3. All chips are revealed together.
4. Each hunter's chip is compared with the vampire's chip in the matrix for day or night.
5. All HP losses happen at the same time.

**Every chip can be used once per fight.** All chips come back after the fight.

**Targets**

- The vampire loses HP to every hunter, targeted or not.
- Only targeted hunters lose HP.
- "All" means every hunter still in the fight. A two-target attack against a lone hunter hits just that hunter.

**The end of a fight**

- A fight ends after three clashes, when the vampire escapes or dies, or when no hunters are left in it.
- The vampire then secretly moves 1-2 roads away, even by day.
- A hunter who fled moves 1 road, to a city of their choice. **[new]**

### Hunter chips

| Chip | Best use |
|---|---|
| Crucifix | Stops teeth completely |
| Peg | Strong all round. The only chip that can kill instantly |
| Silver bullet | Best against wolves |
| Holy water | Best against bats and rats. Stops the vampire from escaping |
| Dodge | Avoids most damage, deals none |
| Escape | Leaves the fight |
| Weapon | Best against servants (section 10) |

### Vampire chips

| Chip | Targets | Special effect |
|---|---|---|
| Strength | 1 | By day, the peg may kill him instantly |
| Claw | 1 | None |
| Teeth | 1 | He regains 2 HP if the target loses HP |
| Wolves | 2 | None |
| Rats | 2 | A target who loses HP misses their next regeneration |
| Bats | All | None |
| Fog | All | Night only. If he plays escape in the next clash, it can't be blocked |
| Dodge | None | None |
| Escape | None | Leaves the fight |

### Instant kill

By day, each hunter who plays the peg against strength has a **2% chance** to kill the vampire at once, whatever his HP. The hunter doesn't have to be the target. It never works at night.

### Escape

- **The vampire's escape** takes him out of the fight unless at least one hunter's chip blocks it. He loses the HP shown either way.
- **A hunter's escape** takes only that hunter out. The others fight on.
- An attack can block a hunter's escape only if that hunter is one of its targets. **[new]**
- If an escape is blocked, the fight goes on.

## 8. Fight matrices

Each cell shows **vampire's HP loss / hunter's HP loss**. Fog's effect on the hunters' damage is already included.

### Night

| Hunter / Vampire | Strength | Claw | Teeth | Wolves | Rats | Bats | Fog | Dodge | Escape |
|---|---|---|---|---|---|---|---|---|---|
| **Crucifix** | 1/4 | 2/2 | 3/0 | 1/2 | 1/1 | 1/1 | 2/0 | 0/0 | 0/0, gets away |
| **Peg** | 4/4 | 4/3 | 3/3 | 2/2 | 2/1 | 1/2 | 1/1 | 0/0 | 0/0, gets away |
| **Silver bullet** | 3/4 | 3/3 | 1/4 | 4/1 | 0/2 | 1/2 | 1/1 | 1/0 | 1/0, gets away |
| **Holy water** | 2/4 | 2/3 | 2/3 | 2/2 | 3/1 | 3/0 | 2/1 | 1/0 | 2/0, **blocked** |
| **Dodge** | 0/0 | 0/1 | 0/1 | 0/1 | 0/1 | 0/2 | 0/1 | 0/0 | 0/0, gets away |
| **Escape** | 0/2, flees | 0/2, flees | 0/2, flees | 0/2, **blocked** | 0/1, flees | 0/1, **blocked** | 0/1, **blocked** | 0/0, flees | both leave |
| **Knife** | 1/4 | 1/3 | 2/3 | 1/2 | 2/1 | 0/2 | 0/1 | 2/0 | 0/0, gets away |
| **Sword** | 2/3 | 2/2 | 2/3 | 3/1 | 3/1 | 0/2 | 1/1 | 0/0 | 0/0, gets away |
| **Pike** | 3/2 | 2/2 | 2/3 | 3/1 | 0/2 | 0/2 | 0/1 | 0/0 | 0/0, gets away |
| **Axe** | 4/4 | 3/4 | 3/4 | 3/2 | 2/1 | 0/2 | 0/1 | 0/0 | 0/0, gets away |

### Day

| Hunter / Vampire | Strength | Claw | Teeth | Wolves | Rats | Bats | Dodge | Escape |
|---|---|---|---|---|---|---|---|---|
| **Crucifix** | 2/2 | 2/1 | 3/0 | 1/2 | 1/1 | 2/0 | 1/0 | 1/0, **blocked** |
| **Peg** | 4/3, **2% kill** | 4/2 | 3/2 | 2/1 | 2/1 | 2/1 | 0/0 | 1/0, gets away |
| **Silver bullet** | 3/3 | 3/2 | 1/3 | 4/0 | 0/1 | 1/1 | 1/0 | 2/0, gets away |
| **Holy water** | 2/3 | 2/2 | 2/2 | 2/1 | 3/1 | 4/0 | 1/0 | 2/0, **blocked** |
| **Dodge** | 0/0 | 0/1 | 0/1 | 0/1 | 0/1 | 0/1 | 0/0 | 0/0, gets away |
| **Escape** | 0/1, flees | 0/1, flees | 0/1, flees | 0/2, **blocked** | 0/1, flees | 0/1, flees | 0/0, flees | both leave |
| **Knife** | 2/3 | 1/2 | 2/2 | 1/1 | 2/1 | 1/1 | 2/0 | 1/0, gets away |
| **Sword** | 3/2 | 3/1 | 3/2 | 3/1 | 3/1 | 1/1 | 0/0 | 1/0, gets away |
| **Pike** | 3/1 | 3/1 | 2/2 | 4/1 | 0/2 | 0/1 | 0/0 | 1/0, gets away |
| **Axe** | 4/3 | 4/2 | 4/3 | 3/1 | 2/1 | 1/1 | 0/0 | 1/0, gets away |

## 9. Plots

The vampire earns **1 plot point for each city he turns**. Spending points doesn't change how many cities he has turned.

| Plot | Cost | Effect |
|---|---|---|
| **False trail** | 1 | The vampire names a city 4-6 roads from one hunter. That hunter must travel there by the shortest way and as fast as possible. They are free again on arrival, or if a fight starts |
| **Corrupt mayor** | 2 | One hunter is arrested in the city they are in, for 4 turns. The vampire must have visited that city earlier in the game |

- Only one plot can run at a time.
- The same hunter can't be the victim of two plots in a row.
- Another hunter who ends a move in the prisoner's city frees them.

## 10. Servants

After every 5th turn the vampire gains a zombie with **2 HP**. He can have at most **3** at once, and gains none while he has 3. A new zombie joins him wherever he is. **[new]**

Each zombie either travels with the vampire or guards a city. He can leave a zombie behind as a guard when he leaves a city. Guards stay secret until a hunter ends a move there. **[new]**

**Protecting the vampire.** In each clash, each zombie with him blocks one hunter of his choice. That hunter's chip works against the zombie instead of the vampire. The vampire's own attack still hits his targets as usual. Zombies with him deal no damage. **[new]**

**Guarding a city.** A hunter who ends a move in a guarded city must fight the zombie for up to three clashes. It deals 1 damage per clash to one hunter there, unless that hunter plays dodge. If it survives, it stays. **[new]**

| Hunter's chip | Effect on a zombie |
|---|---|
| Sword | Kills up to two |
| Axe | Kills one, and the vampire loses 1 HP if he is there |
| Pike | Ignores the zombie and hits the vampire. Against a guard, it deals 1 damage **[new]** |
| Knife | Deals 1 damage |
| Peg, silver bullet, holy water | Kills one |
| Crucifix | Holds it back: no damage either way |
| Dodge, escape | Work as usual, and can't be blocked by a zombie **[new]** |

## 11. Map

40 cities in 5 regions, joined by 70 roads. Every city has 3-5 roads.

| Region | Cities |
|---|---|
| **Transylvania** | Bistrița, Cluj, Târgu Mureș, Sighișoara, Brașov, Sibiu, Alba Iulia, Timișoara |
| **Black Sea** | Ploiești, Bucharest, Craiova, Galați, Iași, Constanța, Varna, Odessa |
| **Balkans** | Belgrade, Novi Sad, Niš, Sofia, Plovdiv, Skopje, Sarajevo, Zagreb |
| **Danube** | Budapest, Debrecen, Szeged, Pécs, Bratislava, Vienna, Graz, Brno |
| **North** | Prague, Kraków, Przemyśl, Lviv, Ternopil, Chernivtsi, Uzhhorod, Košice |

### Roads

Each road is listed once and works both ways.

| From | To |
|---|---|
| Bistrița | Cluj, Târgu Mureș, Chernivtsi, Iași |
| Cluj | Târgu Mureș, Alba Iulia, Debrecen |
| Târgu Mureș | Sighișoara |
| Sighișoara | Sibiu, Brașov |
| Sibiu | Alba Iulia, Brașov, Craiova |
| Alba Iulia | Timișoara |
| Timișoara | Szeged, Belgrade, Craiova |
| Brașov | Ploiești |
| Ploiești | Bucharest, Galați |
| Bucharest | Craiova, Constanța, Varna |
| Galați | Iași, Constanța, Odessa |
| Iași | Chernivtsi, Odessa |
| Constanța | Varna |
| Craiova | Sofia |
| Varna | Plovdiv |
| Belgrade | Novi Sad, Niš, Sarajevo |
| Niš | Sofia, Skopje |
| Sofia | Plovdiv, Skopje |
| Plovdiv | Skopje |
| Skopje | Sarajevo |
| Sarajevo | Zagreb |
| Novi Sad | Szeged, Pécs |
| Zagreb | Pécs, Graz |
| Budapest | Szeged, Debrecen, Pécs, Bratislava, Košice |
| Debrecen | Uzhhorod, Szeged |
| Vienna | Bratislava, Graz, Brno, Prague |
| Bratislava | Brno |
| Graz | Pécs |
| Brno | Prague, Kraków |
| Prague | Kraków |
| Kraków | Košice, Przemyśl |
| Przemyśl | Lviv, Košice |
| Lviv | Ternopil, Uzhhorod |
| Uzhhorod | Košice |
| Ternopil | Chernivtsi, Odessa |

### Railways

Each line joins two cities and counts as one day move.

| From | To |
|---|---|
| Vienna | Budapest, Kraków, Zagreb |
| Budapest | Belgrade, Cluj |
| Belgrade | Sofia |
| Sofia | Varna |
| Cluj | Brașov |
| Brașov | Bucharest |
| Bucharest | Iași |
| Iași | Lviv |
| Lviv | Kraków |

## 12. Still to decide

1. **Who plays:** people on both sides, or one player against a computer. The secret map and chips make sharing one screen difficult.
2. **The other two hunters:** their names, and who has 10, 11 and 12 HP.
3. **Special abilities** for each hunter, if any.
4. **0 HP at night:** the vampire dies at 0 HP at any time. He could instead flee with 1 HP at night, so that only daytime fights can finish him.

## 13. Balance notes

These numbers come from rough simulations with simple computer players. Treat them as a guide, not a forecast.

**Average HP lost in a full fight**, without servants, weapons or escapes:

| Fight | Vampire loses | Hunters lose in total |
|---|---|---|
| Night, 1 hunter | 4.3 | 6.2 |
| Night, 3 hunters | 16.7 | 9.3 |
| Day, 1 hunter | 4.3 | 3.9 |
| Day, 3 hunters | 14.2 | 4.0 |

**Whole games:** hunters won 46-49% against a cautious vampire, and 76% against one who recklessly ambushes lone hunters. Servants were included in a simplified form. Plots, weapons and escapes were not, and neither were the rules marked [new].

**If the hunters win too often:** give rumours only every second dawn.

**If the vampire wins too often:** allow 2 servants instead of 3, shorten the arrest to 3 turns, or let hunters sense him from 1 road away. The last one is strong.

**Watch in playtests:** rats are his favourite attack by day, and the knife and axe are rarely worth playing against him at night.

**For a first playtest**, leave out plots until the fights and the chase work well.
