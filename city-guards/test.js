class QueuedDice extends Dice {
    constructor() {
        super();
        this.queue = [];
        this.defaultRoll = 10;
    }

    load(rolls) {
        this.queue = [...rolls];
    }

    roll(sides) {
        return Math.min(sides, this.queue.shift() ?? this.defaultRoll);
    }
}

class BattleRuleChecks {
    constructor() {
        this.results = [];
    }

    run() {
        this.checkCards();
        this.checkAttacks();
        this.checkRowsAndBlocking();
        this.checkGoblins();
        this.checkGuardAbilities();
        this.checkAreaAttacks();
        this.checkSewerFire();
        this.checkSpellChoice();
        this.checkHex();
        this.checkAmulet();
        this.checkOutcomes();
        return this.results;
    }

    check(description, passed) {
        this.results.push({ description, passed });
    }

    startFight(goblinCount, openerName) {
        const bestiary = new Bestiary();
        const guards = new GuardCatalog().createSquad();
        const monsters = [...bestiary.createGroup('goblin', goblinCount), ...bestiary.createGroup('shaman', 1)];
        const dice = new QueuedDice();
        dice.load([...guards, ...monsters].map(fighter => fighter.name === openerName ? 20 : 1));
        const battle = new Battle(guards, monsters, dice);
        battle.start();
        return battle;
    }

    find(battle, name) {
        return [...battle.guards, ...battle.monsters].find(fighter => fighter.name === name);
    }

    kill(battle, ...names) {
        names.forEach(name => battle.wound(this.find(battle, name), 99));
    }

    namesOf(fighters) {
        return fighters.map(fighter => fighter.name).join();
    }

    checkCards() {
        const { goblin, shaman } = new Bestiary().profiles;
        this.check('the shaman has the same HP as a goblin', shaman.maxHp === goblin.maxHp);
        this.check('but poorer armor', shaman.armorClass === 10 && goblin.armorClass === 12);
        const battle = this.startFight(2, 'Olaf');
        this.check('the highest initiative acts first', battle.currentFighter().name === 'Olaf');
    }

    checkAttacks() {
        let battle = this.startFight(2, 'Olaf');
        const goblin = this.find(battle, 'Goblin 1');
        battle.dice.load([7, 1]);
        const [hit] = battle.attack(battle.currentFighter().weapons[0], goblin);
        this.check('a total equal to the armor class hits', hit.isHit && hit.total === 12 && hit.damage === 6);

        battle = this.startFight(2, 'Elandor');
        const elandor = battle.currentFighter();
        battle.dice.load([2]);
        battle.attack(elandor.weapons[0], battle.monsters[0]);
        this.check('Elandor attacks twice', battle.currentFighter() === elandor && battle.attacksLeft === 1);
        this.check('and cannot defend or drink in between', !battle.canDefend() && battle.availableAbilities().length === 0);
        battle.dice.load([2]);
        battle.attack(elandor.weapons[0], battle.monsters[1]);
        this.check('then his turn ends', battle.currentFighter() !== elandor);
    }

    checkRowsAndBlocking() {
        const battle = this.startFight(3, 'Olaf');
        const [first, middle] = battle.monsters;
        const olaf = this.find(battle, 'Olaf');
        const jerzy = this.find(battle, 'Jerzy');
        const shaman = this.find(battle, 'Goblin shaman');
        this.check('a sword cannot reach the shaman behind goblins', !battle.targetsFor(olaf, olaf.weapons[0]).includes(shaman));
        this.check('a bow can', battle.targetsFor(jerzy, jerzy.weapons[0]).includes(shaman));
        this.check('the 2nd row does not fight hand to hand', battle.targetsFor(jerzy, jerzy.weapons[1]).length === 0);
        this.check('a goblin behind two others has no room', battle.targetsFor(middle, middle.weapons[0]).length === 0);
        this.kill(battle, first.name);
        this.check('with one in front it reaches only the free side',
            this.namesOf(battle.targetsFor(middle, middle.weapons[0])) === 'Olaf');
        this.kill(battle, 'Goblin 2', 'Goblin 3');
        this.check('without goblins a sword reaches the shaman', battle.targetsFor(olaf, olaf.weapons[0]).includes(shaman));
    }

    checkGoblins() {
        let battle = this.startFight(3, 'Goblin 2');
        const middle = battle.currentFighter();
        const [thrown] = battle.playMonsterTurn();
        this.check('a goblin without room throws a dagger', thrown.weapon.name === 'Thrown dagger' && middle.shotsLeft === 2);

        battle = this.startFight(2, 'Goblin 1');
        const goblin = battle.currentFighter();
        const olaf = this.find(battle, 'Olaf');
        battle.dice.load([1, 2, 7]);
        const events = battle.playMonsterTurn();
        this.check('a goblin hides after its attack with 13 or more', events[1].type === 'hide' && goblin.isHidden);
        battle.dice.load([15, 3]);
        const strike = battle.strike(olaf, olaf.weapons[0], goblin);
        this.check('attacks on a hidden goblin use the worse of two dice', strike.rolls.length === 2 && strike.natural === 3);
        battle.dice.load([2]);
        battle.strike(goblin, goblin.weapons[0], olaf);
        this.check('its own attack reveals it', !goblin.isHidden);
        goblin.isHidden = true;
        battle.dice.load([1, 2, 20]);
        const ambush = battle.fightWithWeapons(goblin);
        this.check('after attacking from hiding it stays visible for a round', ambush.every(event => event.type !== 'hide') && !goblin.isHidden);
        battle.dice.load([1, 2, 20]);
        const nextEvents = battle.fightWithWeapons(goblin);
        this.check('then it can hide again', nextEvents.some(event => event.type === 'hide'));
    }

    checkGuardAbilities() {
        let battle = this.startFight(2, 'Olaf');
        const olaf = battle.currentFighter();
        this.check('a healthy squad is offered no healing', battle.abilityBook.healingFor(olaf).length === 0);
        olaf.hp = 5;
        this.check('a wounded Olaf has Second Wind and a potion',
            battle.availableAbilities().map(ability => ability.key).join() === 'secondWind,healingPotion,smokeGrenade');
        battle.dice.load([1, 1]);
        battle.useAbility('healingPotion', olaf);
        this.check('a potion heals 2d4+2 once', olaf.hp === 9 && olaf.supplyOf('healingPotion') === 0);

        battle = this.startFight(2, 'Elandor');
        const elandor = battle.currentFighter();
        this.check('Poison Spray reaches only the front row',
            this.namesOf(battle.targetsFor(elandor, elandor.weapons[1])) === 'Goblin 1,Goblin 2');
        battle.dice.load([9, 5]);
        const [spray] = battle.attack(elandor.weapons[1], battle.monsters[0]);
        this.check('a failed Constitution save means full damage', spray.isHit && spray.damage === 5);

        battle = this.startFight(2, 'Jerzy');
        const jerzy = battle.currentFighter();
        this.check('no Sneak Attack on the shaman behind goblins', !battle.canSneakAttack(jerzy, this.find(battle, 'Goblin shaman')));
        battle.dice.load([10, 1, 1]);
        const [shot] = battle.attack(jerzy.weapons[0], battle.monsters[0]);
        this.check('Sneak Attack adds 1d6', shot.damage === 5);
        this.check('once per fight', !battle.canSneakAttack(jerzy, battle.monsters[1]));
    }

    checkAreaAttacks() {
        let battle = this.startFight(6, 'Olaf');
        const goblins = battle.monsters.slice(0, 6);
        const shaman = battle.monsters[6];
        const areaOf = (key, center) => this.namesOf(battle.areaAttacks.areaFor(key, center)).replace(/Goblin /g, '');
        this.check('a fireball covers 4 positions, a grenade 3',
            areaOf('fireballScroll', goblins[2]) === '2,3,4,5' && areaOf('smokeGrenade', goblins[2]) === '2,3,4');
        this.check('the area never sticks out of the line',
            areaOf('fireballScroll', goblins[0]) === '1,2,3,4' && areaOf('fireballScroll', goblins[5]) === '3,4,5,6');
        this.check('the shaman in the 2nd row has to be aimed at', this.namesOf(battle.areaAttacks.areaFor('fireballScroll', shaman)) === 'Goblin shaman');
        battle.useAbility('smokeGrenade', goblins[1]);
        this.check('smoke covers 3 enemies and uses up a grenade',
            goblins.filter(goblin => goblin.smokedTurns > 0).length === 3 && battle.guards[0].supplyOf('smokeGrenade') === 1);
        this.check('whoever stands in smoke attacks at a disadvantage',
            battle.hindrancesOf(goblins[0], battle.guards[0]).includes('in smoke'));
        battle.turnIndex = battle.order.indexOf(goblins[0]);
        battle.endTurn();
        this.check('it lasts 2 of his turns', goblins[0].smokedTurns === 1);

        battle = this.startFight(4, 'Elandor');
        battle.dice.load([4, 4, 5, 1, 20, 1, 1]);
        const [fire] = battle.useAbility('fireballScroll', battle.monsters[1]);
        this.check('a fireball deals 3d6, half on a Dexterity save', fire.hits.map(hit => hit.damage).join() === '13,6,13,13');
        this.check('it burns, so a troll cannot heal', fire.hits.every(hit => hit.target.isBurned));

        battle = this.startFight(3, 'Jerzy');
        battle.dice.load([1, 1, 1, 20, 1]);
        const [poison] = battle.useAbility('poisonGrenade', battle.monsters[1]);
        this.check('poison smoke deals 2d4, half on a Constitution save', poison.hits.map(hit => hit.damage).join() === '2,1,2');
        this.check('and poisons those who fail', battle.monsters.slice(0, 3).map(monster => monster.poisonedTurns).join() === '1,0,1');
    }

    checkSewerFire() {
        const battle = this.startFight(2, 'Goblin shaman');
        const shaman = battle.currentFighter();
        const hpOf = name => this.find(battle, name).hp;
        battle.dice.load([1, 1, 5, 5, 1, 20]);
        const fire = battle.playMonsterTurn().find(event => event.type === 'fire');
        this.check('the first spell is Sewer Fire on two guards', this.namesOf(fire.hits.map(hit => hit.target)) === 'Olaf,Elandor');
        this.check('a Dexterity save halves it', hpOf('Olaf') === 10 && hpOf('Elandor') === 15);
        this.check('it can be cast twice per fight', shaman.spells.sewerFire === 1);
        const { shamanMagic } = battle;
        this.kill(battle, 'Olaf', 'Elandor');
        this.check('against two guards it hits one', shamanMagic.fireTargetCount() === 1);
        this.kill(battle, 'Jerzy');
        shaman.lastSpell = 'greenSpark';
        this.check('against one guard it is not cast', shamanMagic.chooseSpell(shaman) === 'greenSpark');
    }

    checkSpellChoice() {
        const battle = this.startFight(2, 'Goblin shaman');
        const shaman = battle.currentFighter();
        shaman.lastSpell = 'sewerFire';
        this.check('never Sewer Fire two turns in a row', battle.shamanMagic.chooseSpell(shaman) === 'greenSpark');
        battle.damageDealt.set(this.find(battle, 'Olaf'), 4);
        battle.damageDealt.set(this.find(battle, 'Jerzy'), 7);
        this.check('the Hex is for the guard who did the most damage',
            battle.shamanMagic.chooseSpell(shaman) === 'weakeningHex' && battle.shamanMagic.hexTarget().name === 'Jerzy');
        this.kill(battle, 'Goblin 1', 'Goblin 2');
        this.check('the last shaman draws a dagger', battle.playMonsterTurn()[0].weapon.name === 'Dagger');
    }

    checkHex() {
        const battle = this.startFight(2, 'Goblin shaman');
        const shaman = battle.currentFighter();
        const jerzy = this.find(battle, 'Jerzy');
        battle.damageDealt.set(jerzy, 7);
        battle.dice.load([11]);
        battle.shamanMagic.castWeakeningHex(shaman);
        this.check('a failed Wisdom save means 2 hexed turns', jerzy.hexedTurns === 2 && shaman.spells.weakeningHex === 0);
        battle.dice.load([18, 4]);
        this.check('a hexed guard uses the worse of two dice', battle.strike(jerzy, jerzy.weapons[0], shaman).natural === 4);
        for (const turnsLeft of [1, 0]) {
            battle.turnIndex = battle.order.indexOf(jerzy);
            battle.defend();
            this.check(`after his turn ${turnsLeft} hexed turns are left`, jerzy.hexedTurns === turnsLeft);
        }
    }

    checkAmulet() {
        let battle = this.startFight(2, 'Goblin shaman');
        let olaf = this.find(battle, 'Olaf');
        olaf.amulet = new Amulet();
        battle.dice.load([1, 1, 5, 5, 1, 1]);
        const repel = battle.playMonsterTurn().find(event => event.type === 'repel');
        this.check('the amulet repels Sewer Fire from its wearer', olaf.hp === 20 && repel.target === olaf);
        this.check('but the other guard still burns', this.find(battle, 'Elandor').hp === 10);
        this.check('it costs one of 3 charges', olaf.amulet.charges === 2);

        const goblin = battle.monsters[0];
        battle.dice.load([19, 4]);
        battle.strike(goblin, goblin.weapons[0], olaf);
        this.check('it does not stop a dagger', olaf.hp === 14 && olaf.amulet.charges === 2);
        olaf.amulet.charges = 0;
        this.check('an empty amulet repels nothing', !olaf.canRepelMagic());

        battle = this.startFight(2, 'Goblin shaman');
        olaf = this.find(battle, 'Olaf');
        olaf.amulet = new Amulet();
        const shaman = battle.currentFighter();
        battle.dice.load([1, 6, 1]);
        const [rebound] = battle.shamanMagic.castGreenSpark(shaman);
        this.check('on a 6 the spell flies back at the shaman', rebound.rebound.damage === 3 && shaman.hp === 4);
        battle.damageDealt.set(olaf, 5);
        battle.dice.load([6]);
        battle.shamanMagic.castWeakeningHex(shaman);
        battle.endTurn();
        this.check('a repelled Hex can hex the shaman for 2 turns', shaman.hexedTurns === 2 && olaf.hexedTurns === 0);
    }

    checkOutcomes() {
        let battle = this.startFight(1, 'Olaf');
        this.kill(battle, 'Goblin');
        this.check('the fight goes on while the shaman lives', battle.outcome === null);
        this.kill(battle, 'Goblin shaman');
        this.check('it is won when all monsters are dead', battle.outcome === 'victory');
        battle = this.startFight(1, 'Olaf');
        this.kill(battle, 'Olaf', 'Elandor', 'Strażnik Teksasu', 'Jerzy');
        this.check('it is lost when all guards are dead', battle.outcome === 'defeat');
    }
}
