# City Guards: game design

A story-driven, party-based, turn-based game in the style of Dungeons & Dragons, for the browser (Phaser). It adapts the adventure in `Documents\D&D2\przygoda.rtf`. "City Guards" is a working title.

Items marked **[new]** are proposals that are not in the adventure or in anything decided so far. Everything else comes from the source files or from the author's instructions.

## 1. Story

A small medieval town, N., has ten city guards: commandant Heniek and nine others. Under the town lie sewers with a few bandits and many monsters. The guards are too few to clear them. Five years ago a colleague was killed by a big troll, which was later hunted down.

The player leads one squad of four. They mostly patrol the streets, sometimes investigate crimes, and now and then go down into the sewers.

- **Part I, the interrogation:** a kobold wounded Zuza, the blacksmith's cross-eyed daughter. The squad must decide which of two suspects did it. One is executed. The other goes free and kills her.
- **Part II, two years later:** the merchant Haselbach is murdered by the same kobold, hired by one of the four guards. The squad is sent to kill everything in the sewers, and the kobold carries the proof.

**The point of the story:** in Part I the squad sends someone to his death on weak evidence. In Part II one of them faces the same kind of judgement.

### 1.1 The traitor

Haselbach ruined the traitor's rich family twenty years ago, and he had to join the City Guard. When he caught the escaped kobold, he offered a deal: kill Haselbach and go free. In the struggle the kobold tore a button off his uniform.

**The player knows [new]:** the player controls the whole squad and knowingly plays the traitor in Part II. The other three guards fight under the player's orders, but have their own opinions about the case.

- At the start of Part II the player chooses which of the four is the traitor **[new]**. Jerzy is the suggested choice, because he is the best liar.
- Part I gives no hint that anyone will become a traitor.

## 2. Game flow

| Step | Place | What happens |
|---|---|---|
| 1 | Guardhouse | Heniek's briefing: Zuza was attacked on Wednesday evening at the sewer grate |
| 2 | Cell | Interrogation of Andrzej and Maciek, half an hour |
| 3 | Guardhouse | Zuza identifies the attacker |
| 4 | Scaffold | A short trial and an execution: the convicted kobold lies dead under the gallows. The other suspect is released |
| 5 | Street | Zuza screams. The squad runs out, or stays. Either way they find her dead |
| 6 | Sewers | The chase, which gas always ends |
| 7 | Guardhouse, street | Heniek shouts at everyone. The town mourns Zuza at her bier, by candlelight |
| 8 | Two years later | The deal with the kobold, and the lost button. If the player arrests him, he escapes and they meet again, see 7.0 |
| 9 | Guardhouse | Heniek's second briefing: dirty uniforms and a missing button |
| 10 | Sewers | The slaughter: chambers, traces, fights, secret acts |
| 11 | Hideout | The kobold accuses the traitor. Whom do the guards believe? |
| 12 | Ending | See section 9 |

## 3. The squad

All four are level 2, from the hero sheets. Each has one healing potion (2d4+2). In Part II the player's own guard has 7, and 3 **protection scrolls**, because his death ends the game. Reading a scroll takes a turn in a fight. For 3 rounds no attack, spell or poison can take HP from him. It works only on himself, and not against traps. The Weakening Hex still works.

| Guard | Class | HP | AC | Initiative | Weapons | Row |
|---|---|---|---|---|---|---|
| **Olaf** | Human Fighter | 20 | 18 | +2 | Longsword +5, 1d8+5 (with the +2 for Duelling); Javelin +5, 1d6+3 | 1st |
| **Elandor** | High Elf Fighter | 20 | 16 | +3 | Shortsword and Scimitar, both +5, 1d6+3 | 1st |
| **Strażnik Teksasu** | Wood Elf Artificer | 17 | 20 | +2 | Light Crossbow +4, 1d8+2; Fire Bolt +4, 1d10; Quarterstaff +2, 1d6 | 2nd |
| **Jerzy** | Human Rogue | 17 | 14 | +3 | Shortbow +5, 1d6+3; Dagger +5, 1d4+3 | 2nd |

| Guard | Special |
|---|---|
| **Olaf** | Second Wind once per trip: heals 1d10+2 **[new, standard for his class]**. 2 smoke grenades |
| **Elandor** | Two attacks per turn, one with each blade. Poison Spray: 1d12 to one enemy in the 1st row, Constitution save 10 cancels it. 2 fireball scrolls |
| **Strażnik Teksasu** | Fire Bolt does full damage to swarms and stops the troll's regeneration |
| **Jerzy** | Sneak Attack: +1d6 once per fight, against an enemy that a colleague is fighting hand to hand. 2 poison smoke grenades |

**Area attacks.** Each takes a turn and hits neighbouring positions in one enemy row. Pointing at an enemy shows the area. Dead enemies still take up a position, and the shaman's row has to be aimed at separately. The supply has to last for the whole trip. Hiding, defending and standing behind a gang don't help against them.

| Item | Positions | Effect |
|---|---|---|
| **Smoke grenade** | 3 | The enemies attack at a disadvantage for 2 of their turns. Magic that needs no attack roll still works |
| **Poison smoke grenade** | 3 | 2d4 damage and poisoned for a turn. A Constitution save (12) halves the damage and stops the poison |
| **Fireball scroll** | 4 | 3d6 damage, half on a Dexterity save (12). Full damage to swarms, and the troll can't regenerate that turn |

In my simplified simulation these six items raise the number of squads that live to hear the accusation from about 72% to 82%.

| Skill | Olaf | Elandor | Teksasu | Jerzy | Used for |
|---|---|---|---|---|---|
| Insight | +3 | +3 | +1 | +2 | Seeing through lies |
| Intimidation | +2 | +1 | +1 | +3 | Interrogation |
| Deception | +0 | -1 | -1 | +3 | The traitor's lies |
| Perception | +1 | +3 | +3 | +0 | Searching, noticing secret acts |
| Sleight of Hand | +2 | +3 | +2 | +7 | Secret acts |
| Stealth | +2 | +3 | +2 | +7 | Going ahead alone |

**Death:** 0 HP is dead for good, as in Deserted Mine. There are no reserves **[new]**: the town has only ten guards, and the others have their own duties. **If the player's own guard dies, the game ends at once**, even if the others are alive. The screen where the player chooses a guard says so.

**Between the two parts** everyone is healed and has a potion again.

## 4. Part I

### 4.1 Interrogation [new, except the setup]

Andrzej (1.75 m) and Maciek (1.90 m) are both kobolds with a scar on the left cheek. Maciek is about 9% taller and has darker scales, and his scar is a little smaller. The squad has half an hour, which is **six moves** for both suspects together.

| Move | Roll | Effect |
|---|---|---|
| Ask calmly | Insight, 12 | A true detail about that Wednesday evening, three for each suspect |
| Threaten | Intimidation, 12 | A true detail, or a panicked lie on a failure |
| Use force | None | He confesses to anything. The statement is worthless, and he remembers |
| Give him something to eat | None | Later questions to him roll twice and use the better die. He remembers that too, unless he is beaten |
| Compare the scars | None | Zuza spoke of a big scar. Both have one |

The guard with the best skill asks (Olaf) or threatens (Jerzy). The clues are written down above each suspect.

Every clue can be read both ways. **There is no way to be certain**, and the game never says that a choice was right.

### 4.2 Identification and trial

- Zuza always looks sideways, and recognizes whichever kobold she is shown.
- The player chooses whom to show her, and may show her both: she recognizes both. Then the player picks one. If the player refuses, Heniek decides.
- Within the hour a judge arrives, holds a short trial, and the recognized one is executed.
- **The released kobold is always the attacker.** His name and height are kept for Part II.

### 4.3 The scream

Zuza leaves the guardhouse and is killed at once by the released kobold.

- **Run out:** the squad sees him slip through the grate, and can chase him.
- **Stay:** the townspeople see it. The town thinks worse of the squad.

**The chase** has 2 chambers. The first holds a fight with 2 giant rats, a swarm of rats or 3 spiders. In the second, gas starts to choke everyone: 1d4 damage a turn until they turn back, and they must turn back when everyone is at 1 HP. Pressing on brings only the kobold's taunts. The chase never kills anyone: guards who fall in the fight are unconscious and get up with 1 HP, and gas stops at 1 HP. If the whole squad falls, someone pulls them out of the sewers **[new]**.

### 4.4 What Part I changes later [new]

| In Part I | In Part II |
|---|---|
| The survivor was beaten | He hates the squad: +6 HP. Alone with the traitor, he takes no money and no warning |
| The survivor was treated kindly | He hesitates before he accuses. The traitor can whisper to him: on Deception 13 he names nobody and the case is closed, otherwise +1 suspicion for everyone |
| The squad ran after him | The blacksmith gives them a **protection amulet** in Zuza's memory |
| The squad stayed inside | No amulet at the start, and every guard's suspicion starts 1 higher |

## 5. The sewers

There is no map. The sewers are generated ad hoc, chamber by chamber, and are different in every game.

### 5.1 Entering a chamber

1. Roll **1d3**. On a 1 there are monsters.
2. Otherwise roll **1d10**. On 1-3 there is a trap, on 4-10 the chamber is quiet.
3. After the fight or the trap, the squad can search once, then go on.

Two rules keep the dice from ruining a game **[new]**:
- After a chamber without monsters, the next one always has some.
- Every chamber has its own shade of stone, so it is easy to see that the squad has moved on.

### 5.2 Traps [new]

One random guard is hit, except where noted.

| 1d6 | Trap | Effect |
|---|---|---|
| 1 | Gas | 1d4 to everyone |
| 2 | Slippery stones | Dexterity 12 or 1d4 |
| 3 | Sudden flood | Everyone: Dexterity 10 or 1d4, and nobody can search this chamber |
| 4 | Rusty grate | 1d6 |
| 5 | Bandits' snare | Dexterity 13 or 1d6 and last in the next fight's turn order |
| 6 | Sewage | No damage. A dirty uniform, and a dirty joke |

### 5.3 Searching

A chamber the squad has retreated from can't be searched.

Only the player's own guard, the traitor, can search. The roll is 1d20 + Perception against 10. On a success, roll 1d6.

| 1d6 | Find |
|---|---|
| 1-3 | **A trace of the kobold:** a scale, a wet footprint, a dropped knife |
| 4-6 | Rubbish: rat dung, rotten rags, moldy food leavings or the corpse of a dead cat |

There is no silver, no potion and no amulet to find: this is a sewer. Silver comes only from bandits' bribes.

### 5.4 Finding the kobold [new]

- After **3 traces** the next chamber is his hideout.
- He is found in chamber **10** at the latest.
- The hideout is never earlier than chamber 5.

Few traces mean a long trip, more fights and a weaker squad. That is also what the traitor can cause on purpose.

### 5.5 Every kobold is suspect

Heniek's order is: if in doubt whether it is the one, kill him. Ordinary kobolds in the sewers sometimes have scars too. The player knows the height and name of the survivor, so an attentive player can tell them apart.

## 6. Monsters

### 6.1 From the monster cards

| Monster | HP | AC | Initiative | Attack | Special |
|---|---|---|---|---|---|
| Lizard | 2 | 10 | +0 | Bite +2, 1 damage | Only in groups |
| Spider | 1 | 12 | +2 | Bite +4, 1 damage | Constitution 9 or 1d4 poison |
| Giant rat | 7 | 12 | +2 | Bite +4, 1d4+2 | Pack |
| Swarm of rats | 24 | 10 | +0 | Bites +2, 2d6, or 1d6 at half HP | Weapons do half damage |
| Kobold | 5 | 12 | +2 | Dagger or sling +4, 1d4+2 | Pack |
| Goblin minion | 7 | 12 | +2 | Dagger +4, 1d4+2, hand to hand or thrown | Hides |
| Giant centipede | 9 | 14 | +2 | Bite +4, 1d4+2 | Poisons |

- **Pack:** attacks with advantage while another of its kind is alive.
- **Hides:** after attacking, 1d20 + 6 against the squad's best passive Perception (13). If it succeeds, attacks on it have disadvantage until it attacks again. A goblin that attacks from hiding is seen by everyone: it can't hide in that turn, and stays visible until after its next attack. (Making it impossible to target would leave the guards with nothing to do in most rounds.)
- **Daggers:** a goblin that has no room to attack hand to hand throws a dagger at any guard instead, up to 3 per fight.
- **Poisons:** the victim attacks with disadvantage in its next turn.

### 6.2 The goblin shaman

A goblin minion with the same HP, but weaker, slower and poorly armored, who fights with magic.

| | Goblin minion | Goblin shaman | Change |
|---|---|---|---|
| Strength | 8 | 7 | -13% |
| Dexterity | 15 | 13 | -13% |
| Constitution | 10 | 10 | same |
| HP | 7 | 7 | same |
| AC | 12 | 10 | poor armor: only rags |
| Initiative | +2 | +1 | follows from Dexterity |
| Dagger | +4, 1d4+2 | +3, 1d4+1 | follows from Dexterity |
| Wisdom | 8 | 15 | magic |

He does not hide. He stands in the back row and reaches any of the guards.

| Spell | Targets | Effect | Uses |
|---|---|---|---|
| **Green Spark** | 1 guard | +4 to hit, 1d8+2 lightning | Every turn |
| **Weakening Hex** | 1 guard | Wisdom save 12, or attacks with disadvantage for 2 turns | 1 per fight |
| **Sewer Fire** | **2 guards** | 2d6 fire, Dexterity save 12 for half | 2 per fight, never two turns in a row |

- **Never the whole team:** Sewer Fire hits at most 2 guards, and always at least one fewer than are standing. Against two guards it hits one. Against a single guard he can't cast it.
- **Behaviour:** he starts with Sewer Fire, casts the Hex on the guard who hurt his side the most, and otherwise uses Green Spark. He draws the dagger only when he is the last one alive.
- **How to beat him:** he has only 7 HP and AC 10, so Jerzy's bow, the crossbow or a Fire Bolt hits him easily and can kill him in one hit. The question is whether to spend the first turns on him or on the goblins in front.

### 6.3 The protection amulet

Repels the shaman's magic.

- One guard wears it. It can be handed over between fights, not during one.
- **It has 3 charges.** When a spell would affect the wearer, the amulet uses a charge and repels it completely: no damage, no hex, no roll.
- It protects **only the wearer**. If Sewer Fire hits two guards, the other one still burns.
- **Repelled at the shaman:** roll 1d6. On a 6 the spell flies back and hits him instead **[new]**.
- It does nothing against weapons, poison or gas.

**Where it comes from [new]:** from the blacksmith (section 4.4) and from the first shaman the squad kills. There can be at most 2 in a game.

### 6.4 Added monsters [new]

These are not among the author's cards. Bandits are named in the story, and the troll belongs to its background.

| Monster | HP | AC | Initiative | Attack | Special |
|---|---|---|---|---|---|
| Bandit | 11 | 12 | +1 | Scimitar +3, 1d6+1; Light Crossbow +3, 1d8+1 | Offers 2d6 silver for his life when he is the last one |
| Bandit leader | 22 | 14 | +2 | Two swords +4, 1d6+2 each | One per game |
| Giant lizard | 19 | 12 | +1 | Bite +4, 1d8+2 | None |
| Young troll | 40 | 13 | +1 | Bite +5, 1d6+3; Claws +5, 1d6+3 | Regenerates 5 HP a turn unless burned |

The full troll from Deserted Mine has 84 HP, which four guards of level 2 cannot beat. This one is younger, appears at most once, and the squad may retreat from it.

### 6.5 Who appears where

| Chambers | Groups, each equally likely |
|---|---|
| **1-3** | 3 giant rats and 2 spiders; 4 spiders and 2 lizards; a centipede and 2 giant rats; a swarm of rats and 2 giant rats; **2 goblins and a shaman** |
| **4-6** | 4 goblins and 2 giant rats; **4 goblins and a shaman**; 3 kobolds and 3 giant rats; 2 centipedes and 3 giant rats; 3 bandits and 2 kobolds |
| **7-10** | **4 goblins and 2 shamans**; 3 goblins, 3 kobolds and a shaman; **4 bandits and a shaman**; bandit leader, 3 bandits and 2 kobolds, once; 2 giant lizards, 2 centipedes and 2 lizards; **young troll, 2 goblins and a shaman**, once |

Every group is mixed.

If no shaman has appeared by chamber 7, the first monsters from there on include one **[new]**.

In a simplified simulation, about 17 squads in 20 reach the hideout, with 3-4 guards alive.

**Rest [new]:** at the wall of the hideout every living guard recovers 1d10+2 HP, and Olaf gets his Second Wind back. Without it only about 6 squads in 10 lived to see the accusation. With it and a smaller gang in the hideout, about 3 in 4 do.

## 7. The traitor's game [new]

### 7.0 The deal, or an arrest

The player catches the kobold alone at night, and chooses:

- **Offer him a deal:** the story goes on.
- **Arrest him:** the guard leads him down a street that gets darker and darker. In the dark the kobold bites him and runs away. Then comes a new meeting, **1-5 days or 1-3 weeks later** (days or weeks are equally likely, then 1d5 or 1d3). The guard has a new button, the kobold tears it off again, and the choice comes back. This repeats until the player offers the deal. An arrest changes nothing else.

### 7.1 Suspicion

Each of the other three guards has a suspicion from 0 to 10. It starts at 2, because everybody heard Heniek shout about the missing button. If the squad stayed inside in Part I, it starts at 3.

The player sees it as the guard's mood, not as a number: *trusts you, wonders, watches you, is sure*.

### 7.2 Heniek's second briefing

Each guard rolls 1d6, the traitor first.

- **The traitor** is always scolded for the missing button, whatever he rolls.
- **Everyone who rolled the same** is scolded for a stained uniform. Those guards share the shame, and their suspicion drops by 1.

Before leaving, the traitor can do **one** thing:

| Act | Roll | Success | Failure |
|---|---|---|---|
| Sew on another button | None | The new button does not quite match: +1 suspicion for the guard with the best Perception, -1 for the others | - |
| Steal a button from a colleague | Sleight of Hand, 14 | Now two uniforms lack a button. The kobold's proof is weaker: -2 for everyone at the hideout | +2 for everyone |
| Laugh it off | Deception, 12 | -1 for everyone | +1 for everyone |
| Say nothing | None | No change | - |

### 7.3 Secret acts in the sewers

At most one per chamber, and only when no monsters are left. Holding back in a fight does not count as one.

| Act | Roll | Success | Failure |
|---|---|---|---|
| Hide a trace that was just found | Sleight of Hand, 12 | The trace does not count | It counts, +2 for the guard with the best Perception |
| Blame somebody | Deception, 13 | -1 for one guard, who now suspects another | +1 for that guard |
| Go ahead alone, once 2 traces are found | Stealth, 14 | He meets the kobold alone, see 7.4 | +2 for everyone |
| Let a colleague face danger | None | He holds back for a turn in a fight, and weapons are aimed at the others | +1 for each guard who is hurt that round |

**Dead men doubt nothing.** A guard who falls has no vote at the end. The game does not mention this, but it is true. It also makes every fight harder.

### 7.4 Alone with the kobold

- **Kill him:** a duel, without help. The kobold is surprised: he acts last and loses his first turn, and Jerzy can use Sneak Attack. In a simplified simulation with full health, Jerzy wins about 64%, Strażnik Teksasu 78%, Olaf 91% and Elandor 96%. If the traitor wins, there will be no accusation, only a dead kobold with a button in his pocket. He can take it: Sleight of Hand 10, or whoever searches the body finds it.
- **Pay him:** he leaves the town for all the silver the squad has found. There is no body, and Heniek wants to know why. Not possible if he was beaten in Part I.
- **Warn him:** he prepares. The fight in the hideout is harder, but he does not accuse anyone.

## 8. The hideout

The kobold from Part I: **HP 18, AC 13, two dagger attacks +5, 1d4+3 [new]**, with 4 ordinary kobolds, or 5 if the traitor warned him. His card gives him 5 HP, which would end the finale in one hit. While any of his gang lives, he hides behind it and attacks on him have disadvantage. In a simplified simulation of the whole trip, about 9 squads in 10 that reach him win this fight.

When he falls below half HP, the fight stops, and no blow can kill him before he talks. If he was warned, he fights to the death and says nothing. He points at the traitor, says who hired him, and shows the button.

**The traitor answers.** The player picks a reply, and each living guard decides separately:

> 1d20 + the traitor's Deception, against 6 + the guard's Insight + his suspicion

| Reply | Effect |
|---|---|
| "He lies to save his skin." | No change |
| "Anyone could have lost that button." | -2 to the target if two uniforms lack one, otherwise +1 |
| "You would believe a kobold, after Zuza?" | -1 if the squad chased him in Part I, 0 if it saw him and let him go, +2 if it stayed inside |
| Strike the kobold down | He is silenced. +3 for everyone |
| Confess | No roll, see the endings |

If the traitor killed him alone but could not take the button, the others find it on the body. The same vote follows, without the first and the fourth reply. If only the traitor is left alive, nobody hears the accusation: "No witnesses".

Chance that at least two of three guards believe him, before any reply bonus:

| Traitor | Suspicion 2 | 4 | 6 | 8 | 10 |
|---|---|---|---|---|---|
| Jerzy | 76% | 62% | 47% | 33% | 19% |
| Olaf | 57% | 43% | 28% | 16% | 6% |
| Elandor | 50% | 35% | 21% | 10% | 3% |
| Strażnik Teksasu | 45% | 30% | 18% | 7% | 1% |

## 9. Endings

| Ending | When | What happens |
|---|---|---|
| **Case closed** | Most guards believe the traitor | The kobold is killed. Heniek is pleased. The traitor sews on a new button |
| **A short trial** | Most guards believe the kobold | The same judge, the same hour, the same scaffold as in Part I. The player's guard is shown lying dead on it |
| **Guard against guard** | The votes are tied | A fight inside the squad. The side that survives writes the report |
| **Confession** | The traitor confesses | He is judged. Guards with suspicion 3 or less speak for him, and with two such voices he is banished, not executed. If he is executed, he is shown dead on the scaffold |
| **No witnesses** | He killed the kobold alone and took the button | Nobody knows. Heniek asks one more question about the uniform |
| **He left the town** | He paid the kobold off | No culprit. Another merchant is found dead a year later |
| **You died** | The traitor dies in a fight, a trap or the duel, and a colleague is alive | The colleagues find the kobold and execute him. He lies on the scaffold with X-shaped eyes. "You died. Your colleagues found and executed the kobold Maciek." (or Andrzej) |
| **The sewers keep them** | The whole squad dies | Heniek has five guards left, and a town full of rats |

If the traitor dies in a fight among the guards, "Guard against guard" ends the game, and the other side writes the report.

## 10. Combat

The same rules as in Deserted Mine, with the player controlling all four guards:

- Initiative decides the turn order. Attacks are 1d20 + bonus against AC. A natural 20 doubles the dice, a natural 1 misses.
- Two rows for the guards. Melee monsters reach only the 1st row until it is empty.
- **Blocking:** an enemy with two others in front of it can't attack hand to hand. With one in front, it can attack only on the free side. Magic, thrown and shot weapons ignore this. Guards stand side by side and never block each other.
- Defending gives attackers disadvantage.
- A hit always does at least 1 damage.

**New here:** enemies with spells, saves with Wisdom and Constitution, hiding enemies, the amulet, and retreat (every guard gets one attack from behind, and the monsters stay where they are).

## 11. Look and sound

- Wet stone, green water, lanterns. The guardhouse is warm and brown, and the court is grey.
- Chambers change shade one after another, as in Deserted Mine.
- The button is the only bright brass object in the game, so it is noticed whenever it appears.
- Magic is green. The amulet's shield is a blue flash, with its own sound.
- The dead in the story scenes have X-shaped eyes: Zuza, the convicted kobold, the player's guard if he is executed, and the other kobold if he is killed in the hideout. The view moves closer to them.
- Figures are drawn in code. The monster pictures in `D&D2` are Wizards of the Coast artwork and serve only as a reference, because the game will be published on the web.
- The dialogue is in English, like Deserted Mine **[new]**, with the Polish names kept.

### Sound

Everything is synthesized, without sound files. M turns it off.

- Each place has its own mood: title, night street, day street, guardhouse, cell, court, sewers, fight, final fight, and a heartbeat during the accusation.
- Every speaker has a voice of their own pitch, heard while the text appears.
- Bites, claws and dying vermin have their own sounds.

### Uniforms

The traitor's missing button can be seen on the figure from the deal on. A sewn-on button is silver instead of brass. If the traitor steals one, it is the victim who walks around without it.

## 12. Technical outline

- Phaser 3.55.2 from `../common/phaser.min.js`, plain script tags, one class per file in `files/`, no build step.
- Rules contain no drawing and can be checked on a test page.
- The combat, dice, log, sound and figure classes are **copied** from `deserted-mine/files` and adapted, so that changes here can't break that game.
- New: `AreaAttacks` (grenades and fireball), `Shaman` spells, `Amulet`, `Sewers` (ad hoc chambers and traces), `Interrogation`, `Suspicion`, `SecretActs`, `Verdict`.

### Build order

1. Combat: the four guards against goblins and a shaman, with the amulet. **Written.** The test fight (`test-fight.html`) has 3-4 goblins and one shaman.
2. Sewers: ad hoc chambers, traps, searching, traces, all monsters. **Written** (`test-sewers.html`), up to the door of the hideout.
3. Part I: briefing, interrogation, identification, trial, chase. **Written** (`index.html`; from the briefing on in `test-interrogation.html`, the chase alone in `test-chase.html`).
4. Part II: the deal, the briefing, suspicion and secret acts. **Written** (`test-part2.html`, and in the story after Part I). The story now goes on into step 5.
5. The hideout, the verdict and the endings. **Written.** `test-endings.html` opens each ending directly.
6. Art, sound and balance. **Written:** title screen (`index.html`, also skips to Part II), music, voices, light and mist, balance from a simplified simulation.

The balance comes from a simplified simulation, not from play. The numbers most likely to change are the monster groups in 6.5 and the gang in the hideout.

## 13. Open points

| Point | Used here until decided |
|---|---|
| Does the player knowingly play the traitor? | Yes |
| Is the traitor chosen, fixed or random? | Chosen by the player, with Jerzy suggested |
| `lizard.htm` is a saved search list that shows the tiny Lizard | It appears in groups, together with a giant lizard |
| Bandits and their leader have no cards | Standard bandit, and an invented leader |
| Kobolds are small on the card, but 1.70 m and 1.90 m in the adventure | They are tall. Andrzej is drawn 1.75 m, so that they differ by 5-10% |
| Jerzy's sheet says Lawful Good | Ignored if he is the traitor |
