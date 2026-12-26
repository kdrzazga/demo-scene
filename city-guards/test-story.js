class StoryRuleChecks extends BattleRuleChecks {
    run() {
        this.checkCase();
        this.checkInterrogation();
        this.checkMemories();
        this.checkEncounters();
        this.checkVermin();
        this.checkGas();
        return this.results;
    }

    checkCase() {
        const caseFile = new CaseFile();
        const [andrzej, maciek] = caseFile.suspects;
        const difference = maciek.metres / andrzej.metres - 1;
        this.check('Maciek is 5-10% taller than Andrzej', difference >= 0.05 && difference <= 0.1);
        caseFile.showToZuza('maciek');
        caseFile.showToZuza('maciek');
        this.check('a suspect shown to Zuza is not offered again', caseFile.suspectsNotShown().map(({ key }) => key).join() === 'andrzej');
        this.check('no one is condemned yet', caseFile.executed === null && caseFile.released === null);
        caseFile.condemn('andrzej');
        this.check('one kobold is executed and the other goes free', caseFile.executed === andrzej && caseFile.released === maciek);
    }

    startInterrogation() {
        const dice = new QueuedDice();
        const caseFile = new CaseFile();
        return { dice, caseFile, interrogation: new Interrogation(caseFile, new GuardCatalog().createSquad(), dice), andrzej: caseFile.suspect('andrzej'), maciek: caseFile.suspect('maciek') };
    }

    checkInterrogation() {
        const { dice, interrogation, andrzej, maciek } = this.startInterrogation();
        dice.load([9]);
        const question = interrogation.ask(andrzej);
        this.check('the best guard asks, and 12 gets a detail', question.guard.key === 'olaf' && question.check.total === 12 && interrogation.notes.andrzej.length === 1);
        dice.load([8]);
        this.check('11 gets silence', interrogation.ask(andrzej).answer === null);
        dice.load([1]);
        const threat = interrogation.threaten(maciek);
        this.check('Jerzy threatens, and a failure brings panic', threat.guard.key === 'jerzy' && threat.answer === interrogation.testimonies.maciek.panic);
        interrogation.offerFood(maciek);
        dice.load([2, 15]);
        this.check('a fed kobold talks more easily', interrogation.ask(maciek).check.rolls.length === 2);
        interrogation.useForce(maciek);
        this.check('six moves take the whole half hour', interrogation.isOver() && interrogation.minutesLeft() === 0);

        const patient = this.startInterrogation();
        for (let times = 0; times < 3; times++) {
            patient.dice.load([20]);
            patient.interrogation.ask(patient.andrzej);
        }
        this.check('after three details he has nothing more to tell', !patient.interrogation.hasMoreToTell(patient.andrzej));
    }

    checkMemories() {
        const { caseFile, interrogation, maciek } = this.startInterrogation();
        interrogation.offerFood(maciek);
        this.check('a kobold remembers food', caseFile.isFriendly(maciek));
        interrogation.useForce(maciek);
        this.check('but a beating more', !caseFile.isFriendly(maciek));
        const bestiary = new Bestiary();
        this.check('a beaten one comes back with 6 HP more',
            bestiary.createFugitive(maciek).maxHp === 24 && bestiary.createFugitive(caseFile.suspect('andrzej')).maxHp === 18);
    }

    checkEncounters() {
        const dice = new QueuedDice();
        const chase = new Chase(dice);
        const rollNames = roll => {
            dice.load([roll]);
            return chase.rollMonsters().map(monster => monster.key).join();
        };
        this.check('the chase meets 2 giant rats, a swarm or 3 spiders',
            rollNames(1) === 'giantRat,giantRat' && rollNames(2) === 'ratSwarm' && rollNames(3) === 'spider,spider,spider');
    }

    fightVermin(key, count) {
        const dice = new QueuedDice();
        const guards = new GuardCatalog().createSquad();
        const monsters = new Bestiary().createGroup(key, count);
        return { dice, guards, monsters, battle: new Battle(guards, monsters, dice) };
    }

    checkVermin() {
        const pack = this.fightVermin('giantRat', 2);
        const bite = pack.monsters[0].weapons[0];
        pack.dice.load([3, 15, 1]);
        const packBite = pack.battle.strike(pack.monsters[0], bite, pack.guards[0]);
        this.check('two giant rats bite with advantage', packBite.rolls.length === 2 && packBite.natural === 15);
        pack.monsters[1].takeDamage(99);
        pack.dice.load([3]);
        this.check('a lone giant rat has no advantage', pack.battle.strike(pack.monsters[0], bite, pack.guards[0]).rolls.length === 1);

        const swarm = this.fightVermin('ratSwarm', 1);
        const [rats] = swarm.monsters;
        const teksasu = swarm.guards.find(guard => guard.look === 'teksasu');
        const plainWeapon = { name: 'Club', attackBonus: 5, damage: '1d8+3', attacks: 1 };
        swarm.dice.load([15, 5]);
        this.check('a weapon does half damage to a swarm', swarm.battle.strike(swarm.guards[0], plainWeapon, rats).damage === 4);
        swarm.dice.load([15, 5]);
        this.check('magic does full damage to a swarm', swarm.battle.strike(teksasu, { ...plainWeapon, isMagic: true }, rats).damage === 8);
        rats.hp = 12;
        swarm.dice.load([19, 6]);
        this.check('a swarm at half HP bites for 1d6', swarm.battle.strike(rats, rats.weapons[0], swarm.guards[0]).damage === 6);

        const spiders = this.fightVermin('spider', 1);
        const [spider] = spiders.monsters;
        spiders.dice.load([19, 1, 1, 3]);
        this.check('a failed Constitution check adds spider poison', spiders.battle.strike(spider, spider.weapons[0], spiders.guards[0]).damage === 4);
        spiders.dice.load([19, 1, 15]);
        this.check('a passed Constitution check stops the poison', spiders.battle.strike(spider, spider.weapons[0], spiders.guards[0]).damage === 1);
    }

    checkGas() {
        const dice = new QueuedDice();
        const chase = new Chase(dice);
        const [first, second] = chase.guards;
        first.hp = 0;
        second.hp = 2;
        chase.regroup();
        this.check('an unconscious guard gets up with 1 HP', first.hp === 1 && second.hp === 2);
        dice.load([4, 4, 4, 4]);
        const breaths = chase.breatheGas();
        this.check('gas never takes the last HP', first.hp === 1 && second.hp === 1 && breaths[0].damage === 0 && breaths[1].damage === 1);
        this.check('the squad can go on while anyone has more than 1 HP', !chase.isExhausted());
        chase.guards.forEach(guard => {
            guard.hp = 1;
        });
        this.check('the squad must turn back when everyone has 1 HP', chase.isExhausted());
    }
}
