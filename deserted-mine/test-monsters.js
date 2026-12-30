class MonsterRuleChecks extends ExplorationRuleChecks {
    run() {
        this.checkManyAttacks();
        this.checkWhirlwind();
        this.checkRegeneration();
        this.checkVenomAndPoison();
        this.checkGaze();
        this.checkFireBreath();
        this.checkFireRays();
        this.checkLightInBattle();
        this.checkBranches();
        this.checkMixedGroups();
        this.checkGuaranteedVial();
        this.checkBlackScroll();
        this.checkBond();
        return this.results;
    }

    startFight(mercenaryKeys, monsterKey) {
        const heroes = new HeroCatalog().createParty(mercenaryKeys);
        const monsters = new Bestiary().createGroup(monsterKey, 1);
        const dice = new QueuedDice();
        dice.load([...heroes.map(() => 1), 20]);
        const battle = new Battle(heroes, monsters, dice);
        battle.start();
        return battle;
    }

    expeditionIn(branchKey, mercenaryKeys = ['zawisza', 'kuba'], lengthRoll = 1) {
        const dice = new QueuedDice();
        dice.load([lengthRoll]);
        return new Expedition(dice, mercenaryKeys, branchKey);
    }

    enterOgreLair(mercenaryKeys) {
        const expedition = this.expeditionIn('oreGallery', mercenaryKeys);
        this.enterQuietChamber(expedition);
        this.enterQuietChamber(expedition);
        this.enterChamber(expedition, []);
        return expedition;
    }

    enterLastChamber(expedition) {
        const { branch } = expedition;
        while (branch.chambers.length < branch.length - 1) this.enterQuietChamber(expedition);
        return this.enterChamber(expedition, []);
    }

    raiseOgre() {
        const expedition = this.enterOgreLair(['palladyn', 'zawisza']);
        expedition.searchBody();
        expedition.readScroll();
        return expedition;
    }

    checkManyAttacks() {
        const battle = this.startFight(['zawisza'], 'troll');
        battle.dice.load([1, 15, 1, 1, 15, 1, 1, 15, 1]);
        const strikes = battle.playMonsterTurn().filter(event => event.type === 'attack');
        this.check('a troll bites once and claws twice', strikes.map(event => event.weapon.name).join() === 'Bite,Claws,Claws');
        this.check('its hand-edited damage is used', this.find(battle, 'zawisza').hp === 39);
        const [chimera] = new Bestiary().createGroup('chimera', 1);
        this.check('a chimera bites, gores and claws', chimera.weapons.map(weapon => weapon.name).join() === 'Bite,Horns,Claws');
    }

    checkWhirlwind() {
        let battle = this.startFight(['zawisza', 'lump', 'palladyn', 'lovelas', 'kuba'], 'ogre');
        let ogre = battle.monsters[0];
        const strikesOf = monster => battle.whirl(monster).find(event => event.type === 'whirlwind').strikes;
        const whirlsOnTurn = turn => {
            ogre.turnsTaken = turn;
            return ogre.isWhirlwindDue();
        };
        this.check('an ogre whirls his club on his 1st turn and every odd one', [1, 2, 3, 4, 5].filter(whirlsOnTurn).join() === '1,3,5');
        battle.dice.load([1, 1, 1, 15, 1, 15, 1, 15, 1]);
        const whirlwinds = battle.whirl(ogre).filter(event => event.type === 'whirlwind');
        const strikes = whirlwinds[0].strikes;
        this.check('all his blows land in one swing', whirlwinds.length === 1 && strikes.length === 3);
        this.check('it reaches 2 heroes in the 1st row and 1 in the 2nd',
            strikes.map(strike => strike.target.key).join() === 'zawisza,lump,lovelas');
        this.check('each takes his own 1d4+2', strikes[2].damage === 3);

        battle = this.startFight(['lovelas', 'kuba'], 'ogre');
        ogre = battle.monsters[0];
        this.check('without a 1st row it reaches 2 shooters, never the dwarves',
            strikesOf(ogre).map(strike => strike.target.key).sort().join() === 'kuba,lovelas');
    }

    checkRegeneration() {
        const battle = this.startFight(['zawisza'], 'troll');
        const troll = battle.monsters[0];
        troll.hp = 50;
        battle.openTurn();
        this.check('a troll regains 10 HP in the dark', troll.hp === 60);
        battle.chamber.isLit = true;
        battle.openTurn();
        this.check('light stops a troll\'s regeneration', troll.hp === 60);
    }

    checkVenomAndPoison() {
        let battle = this.startFight(['zawisza'], 'imp');
        let zawisza = this.find(battle, 'zawisza');
        const imp = battle.monsters[0];
        battle.dice.load([15, 1, 5, 2, 2]);
        let event = battle.strike(imp, imp.weapons[0], zawisza);
        this.check('an imp\'s venom adds 2d6 on a failed CON save', event.damage === 8);
        battle.dice.load([15, 1, 9]);
        event = battle.strike(imp, imp.weapons[0], zawisza);
        this.check('a CON total of 11 resists the venom', event.damage === 4);

        battle = this.startFight(['zawisza'], 'basilisk');
        zawisza = this.find(battle, 'zawisza');
        const basilisk = battle.monsters[0];
        battle.dice.load([15, 1, 1, 1, 1]);
        event = battle.strike(basilisk, basilisk.weapons[0], zawisza);
        this.check('a basilisk\'s bite adds 2d6 poison', event.damage === 7);
    }

    checkGaze() {
        let battle = this.startFight(['zawisza'], 'basilisk');
        let zawisza = this.find(battle, 'zawisza');
        const basilisk = battle.monsters[0];
        battle.dice.load([1, 5]);
        battle.gazeAtSomeone(basilisk);
        this.check('one failed gaze save costs a turn', zawisza.losesTurn && !zawisza.isPetrified);
        battle.turnIndex = battle.order.indexOf(zawisza);
        battle.openTurn();
        this.check('that turn is skipped once', battle.currentFighter() !== zawisza && !zawisza.losesTurn);
        battle.dice.load([1, 5]);
        battle.gazeAtSomeone(basilisk);
        this.check('a second failure turns to stone', zawisza.isPetrified);
        this.check('monsters turn to the next row instead',
            battle.targetsFor(basilisk, basilisk.weapons[0]).map(hero => hero.key).join() === 'durgin,tolek');
        zawisza.leaveBattle();
        this.check('stone lasts only until the fight ends', zawisza.isStanding() && zawisza.gazeFailures === 0);

        battle = this.startFight(['zawisza'], 'basilisk');
        zawisza = this.find(battle, 'zawisza');
        this.find(battle, 'durgin').isPetrified = true;
        this.find(battle, 'tolek').isPetrified = true;
        zawisza.gazeFailures = 1;
        battle.dice.load([1, 5]);
        battle.gazeAtSomeone(battle.monsters[0]);
        this.check('the fight is lost when everyone is stone', battle.outcome === 'defeat');
    }

    checkFireBreath() {
        const battle = this.startFight(['zawisza', 'kuba'], 'chimera');
        battle.monsters[0].turnsTaken = 1;
        battle.dice.load([2, 1, 1, 1, 1, 14, 5]);
        const [event] = battle.playMonsterTurn();
        this.check('a chimera breathes fire on its 2nd turn', event.type === 'breath');
        this.check('fire reaches the 1st and 2nd row only', event.hits.map(hit => hit.target.key).join() === 'zawisza,kuba');
        this.check('a DEX save halves it',
            this.find(battle, 'zawisza').hp === 41 && this.find(battle, 'kuba').hp === 22);
    }

    checkFireRays() {
        const battle = this.startFight(['zawisza', 'kuba'], 'flameskull');
        const flameskull = battle.monsters[0];
        this.check('a flameskull can hit any row', battle.targetsFor(flameskull, flameskull.weapons[0]).length === 4);
        const strikes = battle.playMonsterTurn().filter(event => event.type === 'attack');
        this.check('it shoots two rays', strikes.length === 2);
    }

    checkLightInBattle() {
        const battle = this.startBattle(['zawisza', 'lovelas'], 2, 'lovelas');
        const lovelas = this.find(battle, 'lovelas');
        const isOffered = () => battle.abilityBook.availableFor(lovelas).some(option => option.key === 'produceFlame');
        this.check('Lovelas can use Produce Flame in a fight', isOffered());
        battle.dice.load([11]);
        battle.useAbility('produceFlame', lovelas);
        this.check('it lights the chamber, once', battle.chamber.isLit && !isOffered());
    }

    checkBranches() {
        const lengthsOf = branchKey => [1, 2].map(roll => this.expeditionIn(branchKey, undefined, roll).branch.length).join();
        this.check('the Ore gallery has 5 or 6 chambers', lengthsOf('oreGallery') === '5,6');
        this.check('the Deep shaft has 9 or 10', lengthsOf('deepShaft') === '9,10');
        let expedition = this.expeditionIn('oldGallery');
        this.check('the branches follow in order', expedition.nextBranchKey() === 'oreGallery');
        expedition = this.enterOgreLair(['zawisza']);
        this.check('chamber 3 of the Ore gallery is always the ogre\'s',
            expedition.chamber.isOgreLair && expedition.chamber.monsterRoll === null && expedition.chamber.monsters[0].key === 'ogre');
        const last = this.enterLastChamber(expedition);
        this.check('its last chamber has 7 imps', last.monsters.length === 7 && last.monsters[0].key === 'imp');

        expedition = this.expeditionIn('oreGallery', undefined, 2);
        this.enterQuietChamber(expedition);
        this.enterQuietChamber(expedition);
        this.enterChamber(expedition, []);
        const flooded = this.enterChamber(expedition, [1, 2]);
        this.check('quippers live in a flooded chamber', flooded.isFlooded && flooded.monsters[0].key === 'quippers');
    }

    checkMixedGroups() {
        const keysIn = (branchKey, optionRoll) => this.enterChamber(this.expeditionIn(branchKey), [1, optionRoll])
            .monsters.map(monster => monster.key).join();
        this.check('imps, kobolds and a skeleton attack together in the Ore gallery',
            keysIn('oreGallery', 4) === 'imp,imp,imp,kobold,kobold,kobold,skeleton');
        this.check('and in greater numbers in the Deep shaft',
            keysIn('deepShaft', 3) === 'imp,imp,imp,imp,kobold,kobold,kobold,skeleton');
    }

    enterLastOfDeepShaft() {
        const expedition = this.expeditionIn('deepShaft');
        this.enterLastChamber(expedition);
        return expedition;
    }

    checkGuaranteedVial() {
        let expedition = this.enterLastOfDeepShaft();
        this.check('the chimera waits at the end of the Deep shaft',
            expedition.chamber.monsters[0].key === 'chimera' && expedition.nextBranchKey() === null);
        let result = this.search(expedition, 'zawisza', [1]);
        this.check('a party without a vial finds 2 there', result.find.vials.length === 2);
        expedition = this.enterLastOfDeepShaft();
        expedition.vialsFound = 1;
        result = this.search(expedition, 'zawisza', [1]);
        this.check('otherwise that chamber is searched normally', !result.find.vials);
    }

    checkBlackScroll() {
        const withoutReader = this.enterOgreLair(['zawisza']);
        withoutReader.searchBody();
        this.check('without (P)Alladyn no one can read the scroll', withoutReader.hasScroll && withoutReader.scrollReader() === null);

        const expedition = this.raiseOgre();
        const palladyn = this.heroOf(expedition, 'palladyn');
        const ogre = this.heroOf(expedition, 'risen-ogre');
        this.check('reading burns (P)Alladyn for 1 HP', palladyn.hp === 28);
        this.check('the ogre rises with 59 HP in the 1st row', ogre.hp === 59 && ogre.row === 1 && ogre.master === palladyn);
        this.check('holy water stops working', palladyn.supplyOf('holyWater') === 0);
        this.check('Sacred Flame becomes Dark Flame',
            palladyn.weapons[1].name === 'Dark Flame' && palladyn.weapons[1].damage === '2d6');
        this.check('the ogre is not one of the mercenaries', expedition.mercenaries.length === 2);
        this.check('the ogre does not look for gold', expedition.lookForGold().length === 4);
        ogre.hp = 5;
        this.check('the ogre cannot be healed', !ogre.canBeHealed());

        const later = this.enterOgreLair(['palladyn']);
        later.searchBody();
        this.enterChamber(later, []);
        this.check('the scroll works only in the ogre\'s chamber', later.scrollReader() === null);
    }

    checkBond() {
        let expedition = this.raiseOgre();
        let ogre = this.heroOf(expedition, 'risen-ogre');
        this.heroOf(expedition, 'palladyn').hp = 1;
        const trap = this.springTrap(expedition, [1, 5, 1, 2]);
        this.check('the ogre collapses when a trap kills his master', trap.collapsed[0] === ogre && !ogre.isAlive());

        expedition = this.raiseOgre();
        ogre = this.heroOf(expedition, 'risen-ogre');
        this.heroOf(expedition, 'palladyn').hp = 1;
        const [skeleton] = new Bestiary().createGroup('skeleton', 1);
        const heroes = expedition.livingHeroes();
        const battle = new Battle(heroes, [skeleton], expedition.dice);
        expedition.dice.load([...heroes.map(() => 1), 20]);
        battle.start();
        expedition.dice.load([1, 19, 1]);
        const events = battle.playMonsterTurn();
        this.check('and in the middle of a fight',
            events.some(event => event.type === 'collapse' && event.target === ogre) && !ogre.isAlive());
        this.check('the fight goes on without them', battle.outcome === null);
    }
}
