# Deserted Mine: game design

A party-based, turn-based dungeon crawl in Phaser, adapted from the tabletop adventure `przygoda.rtf` and its character sheets.

Mercenaries are hired by the dwarf Durgin to clear an abandoned gold mine. Four go in, three wait in reserve, and not all of them will come back. Durgin is hiding who he really works for.

Rules marked **[new]** are not in the source material or in anything agreed so far. They fill a gap and can be changed freely.

---

## 1. Story

**What the party is told.** The mine closed years ago, when the Baron vanished. Durgin and his men want to reopen it and dig gold like in the good old days. First the monsters have to go.

**What the party is not told.** The greedy Baron became a red dragon. He lies on his gold in the cave to the right of the mine entrance. He could clear the mine himself, but he will not leave his treasure unattended, so he ordered Durgin to hire someone.

**The clues**, in the order the player can meet them:

1. Tavern rumour: the Baron wore three rings on his right hand, a red ruby, a green emerald and a blue sapphire.
2. Tavern rumour: his greed was his undoing.
3. Durgin will not let anyone near the right-hand cave, and his excuses get worse.
4. Vials of dragon's blood turn up in the mine.
5. Durgin wants those vials back, and will spend all his gold on them.
6. The dragon has three rings on its right paw.

---

## 2. Game flow

```
Title -> Tavern -> Castle ruins -> Mine entrance <-> Branch 1, 2, 3
                                        |                 |
                                        |        all branches clear
                                        |                 |
                                        |          Vial buy-back -> leave -> Ending A
                                        |                 |
                                        +-- unknown cave -+-> Betrayal fight -> Ending B or C
```

The unknown cave can be entered from the first visit to the mine entrance. Nothing forces the player to clear the mine first.

### 2.1 Tavern
- Each mercenary starts with 1d4+2 coppers, rolled on screen.
- The notice on the wall gives the job. Durgin and Tolek sit at a table.
- Seven mercenaries have answered the notice (section 3). The player picks **4** to go in. Pointing at a mercenary shows the numbers in the bottom left corner, with a list of spells and scrolls for those who have any. The other **3 stay in the tavern as reserves**.
- To keep the reserves satisfied, Durgin pays for their food, and a lot of it. Each time the player comes for a replacement, the pile of plates is higher.
- At these prices that is a fortune, which is one more clue: where does a dwarf with a closed mine get so much gold? His 18 gold for wages (section 8) is separate. **[new]**
- The regulars are elderly ex-miners, mostly dwarves, living on credit. Talking to them gives the rumours.
- Prices: beer 1 gold, bread 2 silver, meat 3 gold, scrambled eggs 2 gold. With 10 coppers to a silver and 10 silver to a gold, the party cannot afford bread. That is the joke, and the reason to take the job.

### 2.2 Castle ruins
- One illustrated screen on the hill, modelled on Namysłów castle in a worse state, with a ruined smelter beside it.
- The player clicks through rubble and beams, and meets one swarm of rats. This fight teaches the controls.
- The path down towards the Młynówka leads to the mine.

### 2.3 Mine entrance
- The hub. Branches 1 to 3 lead left and down. The unknown cave is on the right.
- The Old gallery and the Ore gallery are open from the start, in any order. The Deep shaft opens when both are clear.
- **Nothing is restored here.** Lost HP stays lost, and used abilities stay used. Mercenaries are expected to die, and that is what the reserves are for.
- Each dead mercenary can be replaced here by one from the reserve, until all three are used. The party never has more than four mercenaries.

---

## 3. The party

Values are taken from the sheets as printed. "Initiative" is the total added to d20, using the sheets' own formula: DEX bonus + initiative bonus.

### 3.1 Mercenaries: always controlled by the player

**Melee fighters: 1st row**

| Name | Class | HP | AC | Initiative | Melee | Ranged | Perception |
|---|---|---|---|---|---|---|---|
| **Zawisza Czarny** | Human Fighter 5 | 44 | 18 | +2 | Longsword +7, 1d8+4, two attacks | Javelin +7, 1d6+4 | +1 |
| **(P)Alladyn** | Human Paladin 5 | 29 | 18 | +0 | Battleaxe +5, 1d8+2, two attacks | Sacred Flame, 2d4, DEX save | +0 |
| **Lump** | Halfling Fighter 4 | 36 | 18 | +4 | Battleaxe +5, 1d8+5 | Javelin +5, 1d6+3 | +1 |
| **Koshalek Opaleck** | Dwarf Fighter 5 | 49 | 19 | +2 | Longsword +7, 1d8+4, two attacks | Javelin +7, 1d6+4 | +2 |

**Shooters: 2nd row**

| Name | Class | HP | AC | Initiative | Melee | Ranged | Perception |
|---|---|---|---|---|---|---|---|
| **Lovelas Legolas** | Wood Elf Ranger 5 | 39 | 15 | +8 | Shortsword +7, 1d6+4, two attacks | Hand crossbow +7, 1d6+4 | +8 |
| **Kuba Rozpruwacz** | Drow Rogue 5 | 28 | 15 | +11 | Dagger +7, 1d4+4, two attacks | Shortbow +7, 1d6+4 | +1 |
| **Gobelin Skavanger** | Goblin Rogue 5 | 19 | 14 | +9 | Rapier +6, 1d8+3 | Shortbow +6, 1d6+3 | +4 |

Lump's 1d8+5 includes the +2 from Duelling, which his sheet spells out.

Koshalek Opaleck comes from `KrasnoludBoss.pdf.old` and Gobelin Skavanger from `GOblin.pdf`. Koshalek is a mercenary who does not know Durgin's secret. **[new]**

**Abilities**

| Name | Ability | Limit |
|---|---|---|
| Zawisza, Koshalek | **Second Wind:** regains 1d10+5 HP. | Once per game |
| Zawisza, (P)Alladyn | **Knight's armour:** stops arrow, stone and gas traps. | Passive |
| (P)Alladyn | **Holy water:** heals 1d4+2 HP. He is also the only one who can read the black scroll. | 5 portions |
| (P)Alladyn | **Scrolls on friends. Magic shield:** +2 AC for 2 rounds, plus the extra rounds below. A hero can have only one at a time. | 3 scrolls |
| (P)Alladyn | **Scrolls on enemies**, each takes his turn and always works. **Weaken:** 25% less damage for 3 rounds, plus the extra rounds below. A weakened troll does not regenerate. The dragon's fire is the exception: only his bites get weaker. | 2 scrolls |
| | **Extra rounds for Magic shield and Weaken:** +1 if the reader's intelligence is 10-13, +2 if it is 14 or more, and +1 on a 2 on 1d2. (P)Alladyn has 10, so his shield lasts 3-4 rounds and his weakness 4-5. A round ends when the reader's turn comes again. | |
| | **Slow:** the enemy acts last for the rest of the fight. If it has already acted, this starts next round. | 4 scrolls |
| | **Paralyze:** the enemy loses 2 turns. Does not work on bosses. | 2 scrolls |
| Zawisza | **Honorable fight bonus:** every 3rd fight he wins gives +3 strength for good. His strength starts at 18 (+4), so 21 gives +1 to hit and damage, 24 gives +3, 27 gives +4 and 30 gives +6. | No cap |
| Lump | **Rat poison:** coats a weapon; the next hit also deals 1d4 per turn for 3 turns. | 3 portions |
| Lovelas | **Produce Flame:** on an Arcana test (d20-1, DC 10) lights the chamber. The party searches with advantage and trolls stop regenerating. Works in a fight too, where it takes his turn. | One attempt per chamber |
| Kuba | **Scroll of invisibility:** cannot be targeted until he attacks, and that attack has advantage. | 3 scrolls |
| Gobelin Skavanger | **Feast on corpses:** after a won fight he can regain 1d4 HP, plus 1 for each of the fallen except skeletons, up to his maximum. Fallen companions count too. The others say what they think of it, and a message says that they feel disgusted. His HP went down from the sheet's 23 to 19 to pay for this. | Once per fight |
| Lovelas | **Shoot the stalactite:** see 5.6. He alone can do it. | Two in the mine |
| Kuba | **Assassinate:** while invisible, kills any enemy at once, except bosses: Durgin, the ogre, basilisk, troll, chimera and dragon. He becomes visible again. | 2 per game |
| Kuba | **Ambush:** in round 1, advantage and +5 damage against anyone who has not acted yet. | Passive |
| Koshalek | **Bomb:** see 5.6. Only a mercenary dwarf carries them, so Durgin and Tolek have none. | 3 bombs |
| Gobelin | **Sneak Attack:** +1d6 damage once per turn while an ally stands in the 1st row (3d6 on the sheet, cut to match the others). **[new]** | Passive |

Sacred Flame's save is DC 10 (8 + proficiency 3 + CHA -1).

### 3.2 Durgin and Tolek: safe 3rd row

| Name | HP | AC | Initiative | Ranged | Melee | Carries |
|---|---|---|---|---|---|---|
| **Durgin** | 38 | 16 with bow, 18 with pickaxe and shield | +4 | Longbow +7, 1d8+2, two shots | Pickaxe +6, 1d6+3, two attacks | 6 healing potions (4+1d4 HP), 18 gold |
| **Tolek** | 25 | 10 | -2 | Hand crossbow +1, 1d6-1, one shot | Pickaxe +1, 1d6-1 | 5 gold |

- They stay in the 3rd row and let the mercenaries die first. Melee enemies cannot reach them while anyone stands in front of them.
- They use pickaxes only when an enemy can reach them.
- Tolek has INT, WIS and CHA of 1. He is the comic relief, and sometimes says things Durgin wishes he had not.

### 3.3 Who controls Durgin

| Situation | Control |
|---|---|
| Moving through the mine, fighting monsters | Player |
| The party approaches the unknown cave | Computer: he objects |
| The party enters the unknown cave | Computer: he and Tolek join the dragon |

Tolek follows the same rule.

### 3.4 Durgin's potions
- Apart from holy water and Second Wind, these are the only healing in the game. All three can also be used between fights. **[new]**
- The player can ask for a potion only when a mercenary is at 25% HP or below. Durgin hands it over, grumbling.
- Potions not handed out are his to drink in the betrayal fight. Using them during the mine makes the final fight easier, though the player only learns that later.

---

## 4. Exploring the mine

There is no fixed map. The mine is made of three branches, and their length is rolled when they are entered: the Old gallery has 4-5 chambers, the Ore gallery 5-6 and the Deep shaft 9-10.

### 4.1 Entering a chamber

1. **Roll 1d3.** On a 1, there are monsters: go to combat.
2. **Otherwise roll 1d10.** On 1-3 a trap goes off. On 4-10 the chamber is quiet.
3. **The party may search**, once per chamber, after any fight or trap.
4. **Move on**, or walk back to the entrance, for example to fetch a replacement.
   On leaving a chamber for the first time, everyone in the party rolls 1d20. On a 19-20 they spot **a piece of gold**. No test is needed, and anyone can find one.

Exceptions:
- The **last chamber** of a branch always has monsters. Beating them marks the branch as clear.
- **Chamber 3 of branch 2** is always the ogre's.
- Cleared chambers stay safe, so the way back needs no rolls.

**Exploring pays.** With six people that is about one gold every two chambers, or roughly 8 gold per game, on top of what searching finds. Mercenaries' gold goes to the party purse. Durgin and Tolek pocket theirs. **[new]**

The original trap chance was 1 on d10. That gives about 7% per chamber, and most games would show no trap at all, hence 1-3.

### 4.2 Traps

**Roll 1d12 for the victim:** 1-2, 3-4, 5-6 and 7-8 are the four mercenaries, 9 is Durgin, 10 is Tolek, 11-12 is everyone. Reroll if that place is empty.

**On 11-12, gas:** methane fumes deal 1 damage to all except Zawisza and (P)Alladyn.

**On 1-10, roll 1d6 for the trap:**

| d6 | Trap | Effect |
|---|---|---|
| 1-2 | Arrow from hiding | 1 damage; bounces off Zawisza and (P)Alladyn |
| 3-4 | Stone falls from the rock | 1 damage; bounces off Zawisza and (P)Alladyn |
| 5-6 | Slipping on goblin dung | DEX test, DC 10. On a failure, 1d2-1 damage |

### 4.3 Searching

The player picks who searches. Roll d20 + Perception against DC 12. On a success, roll 1d6:

| d6 | Found |
|---|---|
| 1 | Nothing |
| 2 | Nothing, or junk: mouldy rags, mouse droppings, fish bones, a toadstool |
| 3 | A copper, or a lump of copper ore |
| 4 | A silver, or a lump of silver |
| 5-6 | Something red glints in the rock: a mining test finds 1d2 vials of dragon's blood |

A lump of ore counts as the same coin in the purse.

**Mining test:** d20 + 3 for Durgin, d20 - 3 for Tolek, DC 10. Only the dwarves know mining, so Durgin sees every vial the party finds.

**Guaranteed vial [new]:** with Lovelas searching every chamber, the party finds about 6 vials in a game. If it has not found any by the last chamber of branch 3, that chamber contains two. Otherwise the buy-back scene could not happen.

### 4.4 Dragon's blood
- Opening a vial lets out a small flame that dies at once.
- Each vial holds 2 portions. When its carrier takes damage, the vial absorbs the whole hit and loses half its volume.
- The player chooses which mercenary carries it, and can pass it on between fights.
- Vials are corked when found, and absorb nothing until the player opens them. This saves them for the dragon. Corks can be changed in a quiet chamber or before a fight. **[new]**

### 4.5 The ogre's chamber
- After the fight, the party sees old clothes in a corner. A closer look shows a skeleton in rags that were once a black cloak.
- Searching the body gives a **black scroll**. No one can read it except (P)Alladyn, who recognises the letters but not the words.
- If he reads it aloud in this chamber:
  - The scroll burns up and hurts his hands for 1 HP.
  - Everyone feels a wave of evil. He has cast a necromancer's spell.
  - His alignment becomes Neutral Evil for the rest of the game.
  - **The dead ogre rises and serves him.**
- **Other consequences [new]:** his holy water stops working. Sacred Flame becomes a dark flame, 2d6 instead of 2d4. The epilogue changes: he can never return to the shrine for good (section 9).
- The player can always leave the scroll unread. If (P)Alladyn is still in reserve, the party can keep the scroll and bring him here later, since cleared chambers are safe.

**The risen ogre**

| HP | AC | Initiative | Attack | Row |
|---|---|---|---|---|
| 59 | 11 | -2 | Greatclub +6, 2d8+4 | 1st |

- He has the ogre's club whirlwind, ready on his 1st turn and every odd one: 2 enemies in the front column and 1 behind, +6, 1d4+2 each. It is shown as one swing that hurts them all at once.
- He joins as an extra member, on top of the four mercenaries, and the player controls him.
- He cannot be healed. He does not search, look for gold or set off traps. **[new]**
- The bond lasts while both exist. If (P)Alladyn dies, the ogre collapses, even in the middle of a fight.
- He stays loyal in the betrayal fight and will attack the dragon and Durgin.

The choice is therefore a real one: a strong fighter now, against the party's cheapest healing and the paladin's soul.

---

## 5. Combat

### 5.1 Layout
Side view, the party on the left and enemies on the right. There is no movement grid. The party stands in three rows:

| Row | Who | Can attack with | Can be hit by |
|---|---|---|---|
| **1st** | Melee fighters, the risen ogre | Melee or ranged | Everything |
| **2nd** | Shooters | Ranged and spells | Ranged attacks and fire breath |
| **3rd** | Durgin and Tolek | Ranged | Ranged attacks only |

- When the 1st row is empty, the next row becomes the front: melee enemies can reach it, and it can use melee weapons.
- The player can move mercenaries between the 1st and 2nd row before each fight. **[new]** Durgin and Tolek never leave the 3rd.

**Blocking.** Within a row, fighters stand in two columns, zigzag. Whoever stands behind may have friends in front, one above and one below:

| Friends in front | Melee attack |
|---|---|
| None | Anyone in the enemy's front row |
| One | Only targets on the open side: at the same height or lower if the friend is above, at the same height or higher if he is below. If no one is there, the outermost enemy on that side |
| Two | Impossible. Monsters pass their turn |

- It works the same for monsters and heroes. The dead do not block.
- It does not limit ranged attacks, spells, bombs, Assassinate, the gaze, fire breath or the club whirlwind.
- In the dragon fight it does not apply to the dwarves behind the party, or to attacks on them. **[new]**

### 5.2 Turn order
Everyone rolls d20 + DEX bonus + initiative bonus. Highest goes first, and the order holds for the whole fight. Monsters have no separate initiative bonus, so their DEX bonus counts twice, matching the heroes.

### 5.3 A turn
One of:
- **Attack** with a melee or ranged weapon. With two attacks, each one can have its own target, and the turn can be ended early.
- **Ability**
- **Item**: holy water, or asking Durgin for a potion
- **Defend**: attacks against this hero have disadvantage until their next turn **[new]**

### 5.4 Attack roll
- d20 + attack bonus, compared with the target's Armor Class. Equal or higher hits, then damage is rolled. A hit always deals at least 1 damage.
- The printed attack bonuses already contain proficiency and STR or DEX.
- A natural 20 always hits and doubles the damage dice. A natural 1 always misses.
- Every roll is shown as dice on screen with its sum, for example `14 + 7 = 21 vs AC 17: hit`.

### 5.5 Dying
- A mercenary at 0 HP is **dead for good**. This is simpler and harsher than D&D, on purpose.
- The party keeps the dead mercenary's vials and coins. Personal items, such as holy water, poison and scrolls, are lost. **[new]**
- If all mercenaries in the mine die, the dwarves run back to the entrance and the reserves form a new party. The surviving monsters keep their wounds. **[new]**
- When no mercenaries are left, in the mine or in reserve, the game ends (Ending C).
- The betrayal fight allows no reserves. If the party dies there, the game ends.

### 5.6 Bombs and stalactites
- **Bombs:** enemies stand in rows of two. Koshalek tosses a bomb on the top or the bottom side, and it hits everyone in the two rows there. Each enemy takes its own 2d6-2, so a lucky one takes 0. There is no attack roll, and swarms take full damage. With one or two rows left there is only one side. **[new: the last two rules]**
- A bomb tossed at the dragon does not reach the dwarves behind the party. Once he is dead, it hits both. **[new]**
- **Stalactites:** one hangs over the enemies in the last chamber of the Old gallery and of the Ore gallery. Lovelas brings it down with 2 or more on d20 (95%), and it kills at once. The player does not choose the victim: it is always the living enemy lowest on the screen. After a miss he can try again.

---

## 6. Monsters

Statistics come from the *Monster Manual* and the monster cards in the D&D folder, using the hand-edited damage on the troll card. Simplifications:
- Swarms take half damage from weapons. All other resistances are ignored.
- Swarms deal the lower damage once at half HP or below.

| Monster | AC | HP | DEX | Attack | Notes |
|---|---|---|---|---|---|
| **Skeleton** | 13 | 1 | +2 | +4, 1d6+2 | Any hit destroys it |
| **Kobold** | 12 | 5 | +2 | +4, 1d4+2 | Advantage while another kobold stands |
| **Swarm of rats** | 10 | 24 | +0 | +2, 2d6 / 1d6 | |
| **Swarm of bats** | 12 | 22 | +2 | +4, 2d4 / 1d4 | |
| **Swarm of insects** | 12 | 22 | +1 | +3, 4d4 / 2d4 | |
| **Swarm of quippers** | 13 | 28 | +3 | +5, 4d6 / 2d6 | Only in flooded chambers |
| **Lemure** | 7 | 13 | -3 | +3, 1d4 | |
| **Imp** | 13 | 10 | +3 | +5, 1d4+3 | CON save DC 11 or 2d6 poison (3d6 in the book) |
| **Ogre** | 11 | 59 | -1 | +6, 2d8+4 | **Club whirlwind** on his 1st turn and every odd one instead of the greatclub: 2 heroes in the 1st row and 1 in the 2nd, +6, 1d4+2 each, shown as one swing that hurts them all at once |
| **Basilisk** | 15 | 52 | -1 | +5, 2d6+3 plus 2d6 poison | Gaze, see below |
| **Flameskull** | 13 | 40 | +3 | +5, 3d6 fire, two ranged attacks | Can hit any row |
| **Troll** | 15 | 84 | +1 | +7, bite 1d4+2 and two claws 1d4 | Regenerates 10 HP per turn unless the chamber is lit or he is weakened |
| **Chimera** | 14 | 114 | +0 | +7, bite 2d6+4, horns 1d12+4, claws 2d6+4 | Fire breath on turns 2, 5, 8..., 5d8, DEX save DC 15 (7d8 in the book). Hits the 1st and 2nd row |

**Basilisk gaze:** once per turn, one hero makes a CON save, DC 12. A failure costs their next turn. A second failure in the same fight turns them to stone until the fight ends. In the book it is permanent, which would end the game too harshly. If everyone still alive is stone at once, the fight is lost. **[new]**

### 6.1 Encounters

Monsters get stronger the further the party is from the entrance.

HP does not come back, so damage adds up over the whole mine.

**Tuning.** The first numbers were far too gentle. A separate simulation of the rules, with a careful player, gave less than one death in the whole mine and an 80-85% chance against the dragon. The groups were made bigger, the imps' venom and the chimera's fire stronger, and the dragon went back to the adventure's 75 HP. The same simulation now gives about two deaths in the mine and a 50-60% chance against the dragon. Later changes and the current dragon numbers are in 7.4. **Latest run** (26 December 2026, 2500 games per party, with timed spells, the ogre's whirlwind on odd turns and the goblin's feast): 83-91% of the parties clear the mine, with 2.3-3.7 deaths, and almost all the lost ones die in the Deep shaft. The goblin eats 1-2 times per game, for about 4 HP each. With 19 HP and the feast he survives the mine in 41% of games, against 46% with 23 HP and no feast. It is a model, not playtesting: real players will differ. **First full playthrough** (25 December 2026, without the dragon fight): 3 of 7 mercenaries survived, some barely, and it felt well balanced. The Ore gallery and the Deep shaft were made longer after that.

| Branch | Chambers 1-2 | From chamber 3 on | Last chamber |
|---|---|---|---|
| **1. Old gallery** | 3-4 skeletons | 6-7 skeletons; or 6 kobolds; or 2 swarms of bats; or 3 kobolds and 4 skeletons; or 4 kobolds and a swarm of bats | 5 skeletons and 2 swarms of rats |
| **2. Ore gallery** | 4 swarms of rats; or 7 lemures; or 3 swarms of insects; or 3 imps, 3 kobolds and a skeleton; or 4 lemures and 2 swarms of rats | Chamber 3: **the ogre** and 3 kobolds. After him: 6 imps; or 3 swarms of quippers if flooded; or 4 imps and 3 lemures | 7 imps |
| **3. Deep shaft** | 6 imps; or 2 flameskulls; or 4 imps, 3 kobolds and a skeleton; or a flameskull and 6 skeletons | Basilisk and 3 imps; or troll and 3 imps | **Chimera** |

**Rats in the Deep shaft:** every 2nd chamber also holds 1-2 swarms of rats, on top of whatever is rolled. If no monsters are rolled, a trap is still possible, and then the rats come. They keep pace with the growing strength of Zawisza and (P)Alladyn's scrolls.

The skeletons near the entrance are earlier teams Durgin hired. **[new]** Ending C pays this off.

I first suggested cutting the chimera as too strong for a low-level party. The sheets show the heroes are level 4 and 5, so with weakened breath it works as the finale of the mine.

---

## 7. The unknown cave

### 7.1 Durgin objects
Each time the player clicks the cave, Durgin takes over the conversation:

1. **Excuse:** it is only an old store room, and the ceiling is about to fall in.
2. **Plea:** they had a deal, and the deal is the mine.
3. **Threat:** his hand is on his bow. Tolek mentions that "the boss doesn't like visitors".
4. The fourth time, the party can go in. The player confirms it, because there is no way back.

If Durgin died in the mine, no one stops the party. Tolek only repeats what Durgin used to say. **[new]**

### 7.2 Scouting [new]
If Kuba is in the party and has a scroll left, he can slip in unseen. He reports a dragon asleep on gold, and makes the ring test from 7.3 for the party. Durgin does not notice.

### 7.3 The betrayal fight
Durgin and Tolek do not move. They stay in the 3rd row, right behind the party, which is now caught in a **crossfire** between them and the dragon.

**Crossfire penalties**, as long as the dragon and at least one dwarf are alive:
- The dwarves shoot the party in the back: their attacks have advantage. Defending cancels it. **[new]**
- There is nowhere to dodge: DEX saves against the dragon's fire are 2 lower. **[new]**

The crossfire ends as soon as one side falls: the dragon, or both dwarves.

**Who can reach whom [new]:** the 1st row fights the dragon hand to hand. The dwarves can be reached by the row nearest to them, normally the 2nd, so moving a melee fighter there is a real option. Ranged attacks reach everyone.

**Sudden fire:** if Koshalek, Zawisza, (P)Alladyn and Lovelas come together without having cleared a single tunnel, the dragon breathes fire as they walk in, before anyone speaks. Each takes 3d6 damage with no save, and all of (P)Alladyn's scrolls burn. His holy water survives. The dwarves stay behind and are not hurt. The usual fire on turn 1 still follows.

**Spotting the rings:** at the start, every mercenary rolls d20 + Perception, DC 12. On a success the player sees the three rings and gets a one-time action, which takes one mercenary's turn: **call him Baron**. He hesitates and loses his next turn. **[new]**

**The Baron-dragon**

| | Source | Game |
|---|---|---|
| AC | 17 | 17 |
| HP | 75 | 75 |
| Bite | +6, 1d10+2 and 1d4 fire, once per turn | Same, **twice** per turn |
| Fire breath | Every 6th turn; each hero saves with DEX DC 13 or takes 1d8+1 | Turns **1, 4, 7...**; **6d8**, half on a success. Hits the 1st and 2nd row |

**Durgin:** two shots per turn at the weakest visible mercenary. Drinks a leftover potion below half HP.
**Tolek:** shoots, usually misses.

The dwarves shoot as long as the dragon lives. Once he falls, every melee fighter can reach them and they switch to pickaxes. The fight is won when all three have fallen. A dwarf who died in the mine does not appear. **[new]**

### 7.4 Why the dragon is stronger than on paper
- As written, the dragon falls in about 3 rounds. **Fire on the 6th turn would almost never happen**, so he breathes on turns 1, 4, 7 and bites twice on the others.
- **His fire is what the vials are for.** With the adventure's 1d8+1, a fresh party that ran straight to him won about 90% of the fights. At 6d8 (27 on average) an open vial is the only good answer.
- Estimates from the simulation (see 6.1), for a party that saves its vials and shares them out evenly:

| Party | Wins |
|---|---|
| Fresh, straight from the tavern, no vials | 3-7%, and about 9% with Koshalek, Zawisza, (P)Alladyn and Lovelas, who meet the sudden fire (33% without it) |
| After clearing the mine, vials kept | 40-65%, depending on the party |
| After clearing the mine, vials sold to Durgin | 2-9% |

- So Durgin's offer in section 8 is a trap for anyone who wants to fight the dragon afterwards.
- Vials spent in the mine keep people alive there, but are missing here.
- The crossfire makes the dwarves dangerous, and their arrows use up portions too. They can be attacked hand to hand, and killing them first ends it.

HP, bites, breath timing and the crossfire are the first values to adjust in playtesting.

---

## 8. The vial buy-back

When all three branches are clear, Durgin meets the party at the entrance and puts all his gold on the table: 18 pieces meant for their wages, plus whatever he picked up in the mine. He wants the vials of dragon's blood.

| Choice | Result |
|---|---|
| **Sell** | The party gets all his gold and loses every vial |
| **Refuse** | Durgin pays only 9 gold, and is openly hostile |
| **No vials left** | Durgin looks relieved and pays 18 gold |

Surviving mercenaries share the money, including those still in reserve.

- After a refusal Durgin skips the excuses: his next objection at the unknown cave is the threat. **[new]**
- If Durgin died in the mine, Tolek pays the 18 gold from his purse and does not ask about the vials. **[new]**

The party can then leave (Ending A) or go to the unknown cave. Selling means facing the dragon without the best protection against him.

---

## 9. Endings

- **A. The good old days.** The party leaves with its pay and the miners go back to work. The last picture is the cave: a pile of gold, and a paw with three rings, red, green and blue. This is the bad ending, and it hints at the real one.
- **B. The Baron is dead.** The dragon falls. The party has the truth about the Baron and takes over his gold. It pays for restoring the castle, and the picture changes from the dead dragon to the rebuilt castle with the survivors in front of it.
- **C. The next team.** The mercenaries die. In the tavern, Durgin pins up a new notice. In the mine, fresh skeletons stand near the entrance, one for each mercenary who died.
- **D. New statues. [new]** Everyone in the mine is turned to stone at once by the basilisk. The Deep shaft gets its statues, and the reserves go on eating.
- **Epilogue for (P)Alladyn**, if he read the scroll and survived. In B he is happy to stay in the castle, because he could never go back to the paladins' shrine: they would feel the aura of evil. In A he does go back, is expelled for what he did and becomes an alcoholic. The last picture is him at a table with a half-empty bottle of vodka.

---

## 10. Look and sound

- 1280 x 720, English text, Polish names kept as they are.
- Dark, warm palette: torchlight on rock, with gold as the accent colour. Red, green and blue together are used **only** for the rings, so the ending reads at a glance.
- The rock changes colour with every chamber: violet, red, brown, grey, then violet again. The mine entrance is brown, so entering a branch is a change too. A chamber looks the same when the party comes back.
- Characters and monsters are drawn for this game. The cards in the D&D folder are published artwork, so they are used as reference and not copied into the repository.
- Dice are always visible and animated, and can be sped up with a click.
- A log at the bottom shows every roll.
- Figures get a dark outline and torchlight shading, breathe slightly, and throw sparks when hit. Critical hits and fire shake the screen.
- All sound is synthesized with WebAudio, without audio files: dice, weapons, spells, fire, coins, traps, and a short tune for victory and defeat.
- Every place has its own background: a tune and a crackling fire in the tavern, wind in the castle, dripping water in the mine, a drum in fights, a slow tune for the title and the endings.
- M, or the label at the bottom, turns the sound off.

---

## 11. Technical outline

Same conventions as the other Phaser games in `demo-scene`: Phaser 3.55.2 from `../common/phaser.min.js`, one class per file in `files/`, plain script tags in the existing `index.html`, no build step.

| Group | Files | Responsibility |
|---|---|---|
| Rules | `Dice`, `Combatant`, `Hero`, `Monster`, `AbilityBook`, `Formation`, `Battle`, `BattleNarrator`, `DragonBattle` | Combat without any drawing, so it can be tested alone |
| Content | `HeroCatalog`, `Bestiary`, `EncounterTable`, `TrapTable`, `LootTable`, `Dialogues`, `Epilogue` | All numbers and text in one place |
| Mine | `Branch`, `Chamber`, `Vial` | Rolling chambers, tracking what is cleared, gold found on the way |
| State | `Expedition` | Party, rows, reserves, risen ogre, purse, vials, potions, scroll, Durgin's suspicion |
| Scenes | `TitleScene`, `PartyScene` (shared by all scenes with the party), `CampScene` (shared by entrance and chamber), `TavernScene` and `ReserveScene` (sharing `TavernStage`), `CastleScene`, `CastleFightScene`, `EntranceScene` (also the buy-back), `ChamberScene`, `BattleScene`, `DragonScene`, `EndingScene` | Drawing and input |
| Interface | `BattleAnimator`, `FighterView`, `StalactiteView`, `DiceView`, `TurnOrderBar`, `ActionBar`, `HeroPanel`, `RecruitPanel`, `RollLog`, `DialogueBox`, `Button`, `TextStyles`, `TextureFactory`, `MonsterPainter`, `FigureFinisher`, `CaveBackdrop`, `CastleBackdrop`, `RestoredCastleBackdrop`, `TavernBackdrop` | Shared by scenes |
| Sound | `SoundBoard`, `Ambience`, `SoundSwitch` | Synthesized effects, background per place, on/off |

A `test.html` page runs the rules with fixed dice, as in `avel`. `test-fight.html` plays only the skeleton fight. `test-branches.html` is the full game, but starts at the mine entrance with every branch open. `test-endings.html` jumps to the buy-back or to any ending.

### Build order
1. Rules, and one playable fight against skeletons (written)
2. One full branch: chambers, traps, searching (written, with the kobolds, bats and rats that branch 1 needs; walking back waits for the entrance in step 4)
3. All monsters, three branches, the ogre's chamber and the risen ogre (written)
4. Entrance, reserves, Durgin's objections, betrayal fight (written)
5. Tavern, castle, buy-back, endings (written)
6. Art, sound and balance (written; the game starts with a title screen. Balance comes from a simulation and still needs playtesting)

Each step can be played on its own.

---

## 12. How unclear source text was read

| Source | Reading used |
|---|---|
| Dragon rolls written with `<=` | Normal D&D direction: equal or higher succeeds |
| Blue ring: sapphire in the adventure, amethyst on Durgin's sheet | Sapphire |
| Durgin's gold: 18 written by hand, 586 generated | 18. The generated coins on all sheets are ignored |
| Slipping damage, "1d2 -1" | 1d2 minus 1, so 0 or 1 |
| Vial entry stops at "(test wiedzy" | Only the mining test is used |
| Dragon damage differs between the adventure and `SMOK.pdf` | The adventure's numbers |
| `BEHOLDER.pdf` | Not mentioned in the adventure, so not used |
| `GOblin.pdf` and `KrasnoludBoss.pdf.old` | Used as the 6th and 7th mercenary |
| `Krasnolud.pdf.old` | Looks like an earlier version of Durgin, so not used |
