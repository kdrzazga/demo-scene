class ExplorationRuleChecks extends BattleRuleChecks {
    run() {
        this.checkBranch();
        this.checkTraps();
        this.checkVials();
        this.checkSearching();
        this.checkLight();
        this.checkGold();
        this.checkHealingBetweenFights();
        this.checkBranchMonsters();
        return this.results;
    }

    newExpedition(mercenaryKeys = ['zawisza', 'kuba'], lengthRoll = 1) {
        const dice = new QueuedDice();
        dice.load([lengthRoll]);
        return new Expedition(dice, mercenaryKeys, 'oldGallery');
    }

    heroOf(expedition, key) {
        return expedition.heroes.find(hero => hero.key === key);
    }

    enterChamber(expedition, rolls) {
        expedition.dice.load(rolls);
        return expedition.branch.enterNextChamber();
    }

    enterQuietChamber(expedition) {
        return this.enterChamber(expedition, [2, 10]);
    }

    springTrap(expedition, rolls) {
        expedition.dice.load(rolls);
        return expedition.springTrap();
    }

    search(expedition, key, rolls) {
        expedition.dice.load(rolls);
        return expedition.search(this.heroOf(expedition, key));
    }

    checkBranch() {
        this.check('a branch has 4 or 5 chambers',
            this.newExpedition(undefined, 1).branch.length === 4 && this.newExpedition(undefined, 2).branch.length === 5);

        let chamber = this.enterChamber(this.newExpedition(), [1, 1, 2]);
        this.check('a 1 on d3 brings 3-4 skeletons to the first chamber',
            chamber.monsters.length === 4 && chamber.monsters.every(monster => monster.key === 'skeleton'));

        chamber = this.enterChamber(this.newExpedition(), [2, 3]);
        this.check('otherwise 1-3 on d10 is a trap', chamber.hasTrap && !chamber.hasMonsters());
        chamber = this.enterChamber(this.newExpedition(), [3, 4]);
        this.check('and 4-10 is quiet', !chamber.hasTrap && !chamber.hasMonsters());

        const expedition = this.newExpedition();
        this.enterQuietChamber(expedition);
        this.enterQuietChamber(expedition);
        chamber = this.enterChamber(expedition, [1, 2]);
        this.check('deeper chambers can hold 6 kobolds',
            chamber.monsters.length === 6 && chamber.monsters[0].key === 'kobold');
        chamber = this.enterChamber(expedition, []);
        this.check('the last chamber always has 5 skeletons and 2 swarms of rats',
            chamber.isLast && chamber.monsterRoll === null && chamber.monsters.map(monster => monster.key).join()
                === 'skeleton,skeleton,skeleton,skeleton,skeleton,rats,rats');
        this.check('the branch is not clear while they stand', !expedition.branch.isClear());
        chamber.monsters.forEach(monster => monster.takeDamage(99));
        this.check('the branch is clear once they fall', expedition.branch.isClear());
    }

    checkTraps() {
        let expedition = this.newExpedition();
        let trap = this.springTrap(expedition, [11]);
        this.check('gas reaches everyone', trap.name === 'Methane' && trap.hits.length === 4);
        this.check('gas hurts Kuba but not Zawisza',
            this.heroOf(expedition, 'kuba').hp === 27 && this.heroOf(expedition, 'zawisza').hp === 44);

        expedition = this.newExpedition();
        trap = this.springTrap(expedition, [1, 1]);
        this.check('an arrow bounces off knight\'s armour', trap.hits[0].isBlocked && this.heroOf(expedition, 'zawisza').hp === 44);

        trap = this.springTrap(expedition, [5, 3, 3]);
        this.check('an empty place is rolled again',
            trap.victimRoll === 3 && trap.hits[0].target.key === 'kuba' && trap.name === 'Falling stone');

        expedition = this.newExpedition();
        trap = this.springTrap(expedition, [3, 5, 5, 2]);
        this.check('slipping hurts on a failed DEX test', trap.hits[0].check.total === 9 && trap.hits[0].damage === 1);
        trap = this.springTrap(expedition, [3, 6, 6]);
        this.check('a total of 10 keeps the balance', trap.hits[0].check.isSuccess && trap.hits[0].damage === 0);
        trap = this.springTrap(expedition, [9, 1]);
        this.check('a 9 hits Durgin', trap.hits[0].target.key === 'durgin');
    }

    checkVials() {
        const expedition = this.newExpedition();
        const kuba = this.heroOf(expedition, 'kuba');
        const zawisza = this.heroOf(expedition, 'zawisza');
        const vial = new Vial();
        kuba.vials.push(vial);
        let trap = this.springTrap(expedition, [3, 1]);
        this.check('an open vial absorbs a whole hit', trap.hits[0].isAbsorbed && kuba.hp === 28 && vial.portions === 1);
        vial.toggleCork();
        trap = this.springTrap(expedition, [3, 1]);
        this.check('a corked vial does not', !trap.hits[0].isAbsorbed && kuba.hp === 27 && vial.portions === 1);
        vial.toggleCork();
        kuba.takeDamage(20);
        this.check('an empty vial is gone', kuba.hp === 27 && kuba.vials.length === 0);

        kuba.vials = [new Vial(), new Vial()];
        kuba.toggleCorks();
        this.check('one click corks all vials of a carrier', kuba.describeVials() === '2 vials, 4 hits, corked');
        expedition.passVial(kuba, zawisza);
        this.check('vials are passed on one at a time', kuba.vials.length === 1 && zawisza.vials.length === 1);
        zawisza.vials.push(new Vial());
        this.check('open and corked vials can be mixed', zawisza.describeVials() === '2 vials, 4 hits, some open');
        zawisza.toggleCorks();
        this.check('then one click opens them all', zawisza.describeVials() === '2 vials, 4 hits, open');
        kuba.vials = [];
        zawisza.vials = [];

        const inherited = new Vial();
        kuba.vials.push(inherited);
        kuba.hp = 0;
        expedition.recoverVials();
        this.check('the party keeps a dead mercenary\'s vials', zawisza.vials.includes(inherited) && kuba.vials.length === 0);
    }

    checkSearching() {
        let expedition = this.newExpedition();
        let chamber = this.enterQuietChamber(expedition);
        let result = this.search(expedition, 'zawisza', [10]);
        this.check('a Perception total of 11 finds nothing', !result.check.isSuccess && result.lootRoll === null);
        this.check('a chamber is searched only once', chamber.isSearched);

        expedition = this.newExpedition();
        this.enterQuietChamber(expedition);
        this.search(expedition, 'zawisza', [11, 4, 1]);
        this.check('a 4 finds silver', expedition.purse.silver === 1);
        this.search(expedition, 'zawisza', [11, 3, 2]);
        this.check('a 3 finds copper', expedition.purse.copper === 1);
        result = this.search(expedition, 'zawisza', [11, 5, 7, 2]);
        this.check('on a 5 or 6 Durgin digs out 1d2 vials with a mining total of 10',
            result.mining.miner.key === 'durgin' && result.find.vials.length === 2 && expedition.vialsFound === 2);
        this.check('found vials are corked', result.find.vials.every(vial => vial.isCorked));
        result = this.search(expedition, 'zawisza', [11, 6, 6]);
        this.check('a mining total of 9 leaves it in the rock', !result.find.vials);
        this.heroOf(expedition, 'durgin').hp = 0;
        result = this.search(expedition, 'zawisza', [11, 6, 13, 1]);
        this.check('Tolek digs when Durgin is dead', result.mining.miner.key === 'tolek' && result.find.vials.length === 1);
    }

    checkLight() {
        const expedition = this.newExpedition(['zawisza', 'lovelas']);
        const chamber = this.enterQuietChamber(expedition);
        expedition.dice.load([11]);
        expedition.tryToLight();
        this.check('Lovelas lights a chamber with an Arcana total of 10', chamber.isLit);
        this.check('he gets one attempt per chamber', expedition.lightBearer() === null);
        const result = this.search(expedition, 'zawisza', [2, 15, 1]);
        this.check('light gives advantage on searching', result.check.rolls.length === 2 && result.check.natural === 15);
        this.enterQuietChamber(expedition);
        this.check('he can try again in the next chamber', expedition.lightBearer().key === 'lovelas');
    }

    checkGold() {
        const expedition = this.newExpedition();
        expedition.dice.load([19, 18, 20, 1]);
        expedition.lookForGold();
        this.check('a 19-20 finds a piece of gold', expedition.purse.gold === 1);
        this.check('the dwarves pocket theirs', expedition.dwarfGold === 19);
    }

    checkHealingBetweenFights() {
        const expedition = this.newExpedition(['zawisza', 'palladyn']);
        const zawisza = this.heroOf(expedition, 'zawisza');
        zawisza.hp = 5;
        const keys = expedition.healingOptions().map(option => option.key).sort().join();
        this.check('healing is offered once per source between fights', keys === 'healingPotion,holyWater,secondWind');
        zawisza.isDefending = true;
        zawisza.isInvisible = true;
        expedition.endBattle();
        this.check('wounds stay after a battle, battle effects do not',
            zawisza.hp === 5 && !zawisza.isDefending && !zawisza.isInvisible);
    }

    checkBranchMonsters() {
        const bestiary = new Bestiary();
        const dice = new QueuedDice();
        const heroes = new HeroCatalog().createParty(['zawisza']);
        const zawisza = heroes[0];
        const kobolds = bestiary.createGroup('kobold', 2);
        let battle = new Battle(heroes, kobolds, dice);
        dice.load([2, 15, 1]);
        let event = battle.strike(kobolds[0], kobolds[0].weapons[0], zawisza);
        this.check('a kobold has advantage beside another kobold', event.rolls.length === 2 && event.natural === 15);
        kobolds[1].takeDamage(99);
        dice.load([2]);
        event = battle.strike(kobolds[0], kobolds[0].weapons[0], zawisza);
        this.check('a lone kobold does not', event.rolls.length === 1);

        const [rats] = bestiary.createGroup('rats', 1);
        battle = new Battle(heroes, [rats], dice);
        dice.load([10, 5]);
        event = battle.strike(zawisza, zawisza.weapons[0], rats);
        this.check('a swarm takes half damage from weapons', event.damage === 4 && rats.hp === 20);
        zawisza.hp = 44;
        rats.hp = 12;
        dice.load([18, 3]);
        event = battle.strike(rats, rats.weapons[0], zawisza);
        this.check('a swarm at half HP bites for one die', event.isHit && event.damage === 3);
    }
}
