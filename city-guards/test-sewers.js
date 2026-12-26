class SewerRuleChecks extends BattleRuleChecks {
    run() {
        this.checkChambers();
        this.checkEncounters();
        this.checkTraps();
        this.checkSearching();
        this.checkAmulets();
        this.checkNewMonsters();
        this.checkBribeAndRetreat();
        return this.results;
    }

    startTrip() {
        const dice = new QueuedDice();
        return { dice, sewers: new Sewers(new GuardCatalog().createSquad(), dice, new CaseFile().suspect('maciek')) };
    }

    enter({ dice, sewers }, ...rolls) {
        dice.load(rolls);
        return sewers.enterNextChamber();
    }

    fight(...groups) {
        const dice = new QueuedDice();
        const guards = new GuardCatalog().createSquad();
        const monsters = groups.flatMap(([key, count]) => new Bestiary().createGroup(key, count));
        return { dice, guards, monsters, battle: new Battle(guards, monsters, dice) };
    }

    checkChambers() {
        const trip = this.startTrip();
        this.check('1 on 1d3 means monsters', this.enter(trip, 1, 1).monsters.length === 5);
        const trapped = this.enter(trip, 2, 3);
        this.check('3 on 1d10 means a trap', trapped.hasTrap && trapped.monsters.length === 0);
        const overdue = this.enter(trip, 1);
        this.check('after a chamber without monsters the next one has some', overdue.monsterRoll === null && overdue.monsters.length > 0);
        this.check('4 on 1d10 means a quiet chamber', !this.enter(trip, 2, 4).hasTrap);

        const { sewers } = this.startTrip();
        sewers.traces = 3;
        this.check('3 traces lead to the hideout from chamber 5', !sewers.isHideoutAt(4) && sewers.isHideoutAt(5));
        sewers.traces = 2;
        sewers.guards[0].takeDamage(12);
        sewers.guards[0].supplies.secondWind = 0;
        sewers.guards[1].takeDamage(99);
        sewers.dice.load([5]);
        const rested = sewers.rest();
        this.check('a rest heals 1d10+2 and brings back Second Wind', sewers.guards[0].hp === 15 && sewers.guards[0].supplies.secondWind === 1);
        this.check('but not the dead', rested.length === 3 && sewers.guards[1].hp === 0);
        this.check('without them it is in chamber 10', !sewers.isHideoutAt(9) && sewers.isHideoutAt(10));
    }

    checkEncounters() {
        const table = new EncounterTable(new QueuedDice());
        this.check('every group is mixed', [...table.early, ...table.middle, ...table.deep].every(group => Object.keys(group).length > 1));
        this.check('from chamber 7 on a shaman must appear if none has', table.groupsFor(7).every(group => group.shaman));
        table.metKeys = new Set(['shaman', 'youngTroll', 'banditLeader']);
        this.check('the troll and the bandit leader appear only once',
            table.groupsFor(8).length > 0 && !table.groupsFor(8).some(group => group.youngTroll || group.banditLeader));
    }

    checkTraps() {
        const { dice, sewers } = this.startTrip();
        const [olaf] = sewers.guards;
        dice.load([1, 2, 2, 2, 2]);
        this.check('gas hurts everyone', sewers.trapTable.spring(sewers.guards).hits.filter(hit => hit.damage === 2).length === 4);
        this.enter({ dice, sewers }, 2, 1);
        dice.load([3]);
        sewers.springTrap();
        this.check('a flooded chamber cannot be searched', !sewers.chamber.canBeSearched);
        dice.load([5, 1, 2, 3]);
        sewers.trapTable.spring(sewers.guards);
        const battle = new Battle(sewers.guards, new Bestiary().createGroup('lizard', 1), dice);
        const wasSnared = olaf.isSnared;
        dice.load([20]);
        battle.start();
        this.check('a snared guard acts last, once', wasSnared && battle.order[4] === olaf && !olaf.isSnared);
    }

    checkSearching() {
        const trip = this.startTrip();
        const { dice, sewers } = trip;
        const elandor = sewers.guards.find(guard => guard.key === 'elandor');
        this.enter(trip, 2, 10);
        dice.load([7, 1]);
        const { find } = sewers.search(elandor);
        this.check('a search with 10 or more can find a trace', sewers.traces === 1 && find.text.includes('dark red'));
        this.check('a chamber is searched once', !sewers.chamber.canBeSearched);
        dice.load([6]);
        this.check('a search below 10 finds nothing', sewers.search(elandor).find === null);
        dice.load([20, 4, 4]);
        this.check('mostly there is only rubbish, like a dead cat', sewers.search(elandor).find.text.includes('dead cat'));
        dice.load([20, 5, 1]);
        sewers.search(elandor);
        this.check('no silver and no potions in a sewer', sewers.silver === 0 && elandor.supplyOf('healingPotion') === 1);
        dice.load([20, 6, 2]);
        this.check('and no amulets', sewers.search(elandor).find.text === 'rotten rags' && sewers.unclaimedAmulets.length === 0);
    }

    checkAmulets() {
        const trip = this.startTrip();
        const { dice, sewers } = trip;
        const [olaf, elandor] = sewers.guards;
        this.enter(trip, 2, 10);
        const killShaman = () => {
            const battle = new Battle(sewers.livingGuards(), new Bestiary().createGroup('shaman', 1), dice);
            battle.wound(battle.monsters[0], 99);
            sewers.finishFight(battle);
        };
        killShaman();
        killShaman();
        this.check('only the first dead shaman leaves an amulet', sewers.unclaimedAmulets.length === 1);
        sewers.claimAmulet(olaf);
        sewers.swapAmulets(olaf, elandor);
        this.check('an amulet can be handed over', olaf.amulet === null && elandor.canRepelMagic());
        elandor.takeDamage(99);
        sewers.recoverAmulets();
        this.check('the amulet of a dead guard is not lost', sewers.unclaimedAmulets.length === 1 && elandor.amulet === null);
    }

    checkNewMonsters() {
        const nest = this.fight(['centipede', 1]);
        const [centipede] = nest.monsters;
        const [olaf] = nest.guards;
        nest.dice.load([19, 1]);
        nest.battle.strike(centipede, centipede.weapons[0], olaf);
        nest.dice.load([15, 3]);
        this.check('centipede poison gives the next attack a disadvantage',
            nest.battle.strike(olaf, olaf.weapons[0], centipede).rolls.length === 2);

        const lair = this.fight(['youngTroll', 1]);
        const [troll] = lair.monsters;
        const teksasu = lair.guards.find(guard => guard.key === 'teksasu');
        troll.hp = 20;
        lair.battle.regenerate(troll);
        this.check('a wounded troll heals 5 HP', troll.hp === 25);
        lair.dice.load([15, 3]);
        lair.battle.strike(teksasu, teksasu.weapons.find(weapon => weapon.isFire), troll);
        lair.battle.regenerate(troll);
        this.check('fire stops it for one turn', troll.hp === 22);
        lair.battle.regenerate(troll);
        this.check('then it heals again', troll.hp === 27);
        this.check('the troll bites and claws',
            lair.battle.fightWithWeapons(troll).map(event => event.weapon.name).join() === 'Bite,Claws');

        const camp = this.fight(['banditLeader', 1], ['bandit', 1]);
        this.check('the bandit leader attacks twice', camp.battle.fightWithWeapons(camp.monsters[0]).length === 2);

        const mixed = this.fight(['kobold', 1], ['giantRat', 1]);
        this.check('a pack needs two of the same kind', !mixed.battle.hasPackSupport(mixed.monsters[0]));
    }

    checkBribeAndRetreat() {
        const { battle, monsters, dice } = this.fight(['bandit', 2]);
        this.check('two bandits offer no bribe', battle.bribingMonster() === null);
        battle.wound(monsters[0], 99);
        this.check('the last one does', battle.bribingMonster() === monsters[1]);
        dice.load([3, 4]);
        battle.takeBribe();
        this.check('a bribe of 2d6 silver ends the fight', battle.bribe === 7 && battle.outcome === 'victory');

        const chase = this.fight(['giantRat', 2]);
        this.check('retreat is possible only in the sewers', !chase.battle.canRetreat());
        chase.battle.allowsRetreat = true;
        const events = chase.battle.retreat();
        this.check('a retreat costs one attack on every guard',
            events.filter(event => event.type === 'attack').length === 4 && chase.battle.outcome === 'retreat');
    }
}
