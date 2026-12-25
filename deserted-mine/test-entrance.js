class EntranceRuleChecks extends MonsterRuleChecks {
    run() {
        this.checkReserves();
        this.checkWalking();
        this.checkOpeningBranches();
        this.checkObjections();
        this.checkScouting();
        this.checkBreathTurns();
        this.checkBetrayal();
        this.checkCallingBaron();
        this.checkTraitors();
        this.checkCrossfire();
        this.checkRingTest();
        return this.results;
    }

    expeditionWithReserves(reserveKeys) {
        const dice = new QueuedDice();
        dice.load([1]);
        return new Expedition(dice, ['zawisza', 'kuba'], 'oldGallery', reserveKeys);
    }

    startDragonFight() {
        const expedition = this.expeditionIn('oldGallery');
        const traitors = expedition.betray();
        const [dragon] = new Bestiary().createGroup('baron', 1);
        const battle = new DragonBattle(expedition.livingHeroes(), dragon, traitors, expedition.dice, true);
        battle.dice.load([1, 1, 20, 1, 1]);
        battle.start();
        return battle;
    }

    giveTurnTo(battle, fighter) {
        battle.turnIndex = battle.order.indexOf(fighter);
    }

    keysOf(fighters) {
        return fighters.map(fighter => fighter.key).join();
    }

    checkReserves() {
        let expedition = this.expeditionWithReserves(['lump']);
        const zawisza = this.heroOf(expedition, 'zawisza');
        const kuba = this.heroOf(expedition, 'kuba');
        const vial = new Vial();
        this.check('no reserve comes while everyone lives', !expedition.hasVacancy());
        zawisza.hp = 10;
        kuba.vials.push(vial);
        kuba.hp = 0;
        this.check('a dead mercenary can be replaced', expedition.hasVacancy());
        expedition.fetchReserve(expedition.reserves[0]);
        this.check('the reserve takes the dead one\'s place',
            this.keysOf(expedition.mercenaries) === 'zawisza,lump' && this.keysOf(expedition.heroes) === 'zawisza,lump,durgin,tolek');
        this.check('nothing is healed at the entrance', zawisza.hp === 10);
        this.check('the vial stays in the party', expedition.livingMercenaries().some(hero => hero.vials.includes(vial)));
        this.check('each reserve comes only once', expedition.reserves.length === 0 && !expedition.hasVacancy());

        expedition = this.expeditionWithReserves(['lump']);
        this.heroOf(expedition, 'kuba').vials.push(vial);
        this.heroOf(expedition, 'zawisza').hp = 0;
        this.heroOf(expedition, 'kuba').hp = 0;
        this.check('a dead party is not the end while a reserve waits', expedition.isLost() && !expedition.isOver());
        expedition.fetchReserve(expedition.reserves[0]);
        this.check('the reserve inherits the vials', !expedition.isLost() && this.heroOf(expedition, 'lump').vials.includes(vial));
        this.heroOf(expedition, 'lump').hp = 0;
        this.check('the game ends when no one is left', expedition.isOver());
    }

    checkWalking() {
        const expedition = this.expeditionIn('oldGallery');
        const first = this.enterQuietChamber(expedition);
        this.check('gold is sought once per chamber',
            expedition.lookForGoldOnce().length === 4 && expedition.lookForGoldOnce().length === 0);
        this.enterQuietChamber(expedition);
        expedition.branch.returnToEntrance();
        this.check('known chambers need no rolls on the way back in',
            !expedition.branch.goDeeper() && expedition.chamber === first && !expedition.branch.goDeeper());
        expedition.dice.load([1, 1]);
        this.check('the next one is new', expedition.branch.goDeeper() && expedition.chamber.number === 3);
        const [slain, survivor] = expedition.chamber.monsters;
        slain.takeDamage(99);
        expedition.branch.returnToEntrance();
        for (let step = 0; step < 3; step++) expedition.branch.goDeeper();
        const waiting = expedition.chamber.livingMonsters();
        this.check('surviving monsters wait where they were', waiting.includes(survivor) && !waiting.includes(slain));
    }

    clearBranch(expedition) {
        while (!expedition.branch.isClear()) {
            this.enterQuietChamber(expedition).monsters.forEach(monster => monster.takeDamage(99));
        }
    }

    checkOpeningBranches() {
        const expedition = this.expeditionIn('oldGallery');
        const openKeys = () => expedition.openBranchKeys().join();
        this.check('both galleries are open at first', openKeys() === 'oldGallery,oreGallery');
        this.clearBranch(expedition);
        this.check('clearing one gallery does not open the Deep shaft', openKeys() === 'oldGallery,oreGallery');
        expedition.startBranch('oreGallery');
        this.clearBranch(expedition);
        this.check('clearing both opens the Deep shaft', openKeys() === 'oldGallery,oreGallery,deepShaft');
        expedition.startBranch('oldGallery');
        this.check('a cleared branch stays clear', expedition.branch.isClear() && !expedition.isMineClear());
    }

    checkObjections() {
        let expedition = this.expeditionIn('oldGallery');
        const objections = [1, 2, 3, 4].map(() => expedition.raiseObjection());
        this.check('Durgin objects three times, then the party gets past him',
            objections[0] === 0 && objections[1] === 1 && objections[2] === 2 && objections[3] === null);
        expedition = this.expeditionIn('oldGallery');
        this.heroOf(expedition, 'durgin').hp = 0;
        this.check('a dead Durgin does not object', expedition.raiseObjection() === null);

        const dialogues = new Dialogues();
        const threat = dialogues.objections[2];
        this.check('Tolek\'s slip and the answer to it need Tolek',
            dialogues.linesFor(threat, ['durgin', 'tolek']).length === 4 && dialogues.linesFor(threat, ['durgin']).length === 2);
    }

    checkScouting() {
        const expedition = this.expeditionIn('oldGallery');
        expedition.dice.load([11]);
        const { scout } = expedition.sendScout();
        this.check('Kuba spends a scroll to scout the cave', scout.key === 'kuba' && scout.supplyOf('invisibility') === 2);
        this.check('a Perception total of 12 spots the rings', expedition.hasSpottedRings);
        this.check('he scouts only once', expedition.scout() === null);
        this.check('no one scouts without Kuba', this.expeditionIn('oldGallery', ['zawisza']).scout() === null);
    }

    checkBreathTurns() {
        const breathTurnsOf = key => {
            const [monster] = new Bestiary().createGroup(key, 1);
            return [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].filter(turn => {
                monster.turnsTaken = turn;
                return monster.isBreathDue();
            }).join();
        };
        this.check('the dragon breathes fire on turns 1, 4, 7 and 10', breathTurnsOf('baron') === '1,4,7,10');
        this.check('the chimera does on turns 2, 5 and 8', breathTurnsOf('chimera') === '2,5,8');
    }

    checkBetrayal() {
        const battle = this.startDragonFight();
        const zawisza = this.find(battle, 'zawisza');
        const kuba = this.find(battle, 'kuba');
        this.check('Durgin and Tolek stand with the dragon',
            this.keysOf(battle.heroes) === 'zawisza,kuba' && this.keysOf(battle.monsters) === 'baron,durgin,tolek');
        this.check('1st row melee reaches only the dragon', this.keysOf(battle.targetsFor(zawisza, zawisza.weapons[0])) === 'baron');
        this.check('shooters reach all three', battle.targetsFor(kuba, kuba.weapons[0]).length === 3);
        battle.dice.load([1, 1, 1, 1, 1, 1, 1, 20]);
        const [event] = battle.playMonsterTurn();
        this.check('the dragon opens with fire, halved by a DEX save',
            event.type === 'breath' && zawisza.hp === 38 && kuba.hp === 25);
        this.giveTurnTo(battle, battle.dragon);
        const bites = battle.playMonsterTurn().filter(strike => strike.type === 'attack');
        this.check('then he bites twice', bites.length === 2 && bites.every(bite => bite.weapon.name === 'Bite'));
    }

    checkCallingBaron() {
        const battle = this.startDragonFight();
        const kuba = this.find(battle, 'kuba');
        const isOffered = () => battle.availableAbilities().some(ability => ability.key === 'callBaron');
        this.giveTurnTo(battle, kuba);
        this.check('whoever knows about the rings can call him Baron', isOffered());
        battle.useAbility('callBaron', kuba);
        this.giveTurnTo(battle, battle.dragon);
        battle.openTurn();
        this.check('the dragon loses his next turn', battle.currentFighter() !== battle.dragon && !battle.dragon.losesTurn);
        this.giveTurnTo(battle, kuba);
        this.check('it works only once', !isOffered());
    }

    checkTraitors() {
        const battle = this.startDragonFight();
        const [dragon, durgin, tolek] = battle.monsters;
        this.find(battle, 'kuba').hp = 5;
        durgin.hp = 18;
        this.giveTurnTo(battle, durgin);
        battle.dice.load([3]);
        const [drink] = battle.playMonsterTurn();
        this.check('Durgin drinks his own potion below half HP',
            drink.type === 'heal' && durgin.hp === 25 && durgin.supplyOf('healingPotion') === 5);
        this.giveTurnTo(battle, durgin);
        battle.dice.load([1, 1, 1, 1]);
        let strikes = battle.playMonsterTurn().filter(event => event.type === 'attack');
        this.check('then he shoots twice at the weakest mercenary',
            strikes.length === 2 && strikes.every(strike => strike.target.key === 'kuba' && strike.weapon.name === 'Longbow'));
        battle.wound(dragon, 999);
        this.check('the fight goes on while the dwarves stand', battle.outcome === null);
        this.giveTurnTo(battle, durgin);
        battle.dice.load([1, 1]);
        strikes = battle.playMonsterTurn().filter(event => event.type === 'attack');
        this.check('without the dragon he has to use his pickaxe',
            strikes.every(strike => strike.target.key === 'kuba' && strike.weapon.name === 'Pickaxe'));
        battle.wound(durgin, 999);
        battle.wound(tolek, 999);
        this.check('the fight is won when all three have fallen', battle.outcome === 'victory');
    }

    checkCrossfire() {
        let battle = this.startDragonFight();
        let zawisza = this.find(battle, 'zawisza');
        const kuba = this.find(battle, 'kuba');
        let [dragon, durgin, tolek] = battle.monsters;
        const meleeTargetsOf = hero => this.keysOf(battle.targetsFor(hero, hero.weapons.find(weapon => !weapon.isRanged)));
        battle.dice.load([2, 15, 1]);
        let event = battle.strike(durgin, durgin.weapons[0], zawisza);
        this.check('in the crossfire the dwarves shoot with advantage', event.rolls.length === 2 && event.natural === 15);
        zawisza.isDefending = true;
        battle.dice.load([2]);
        event = battle.strike(durgin, durgin.weapons[0], zawisza);
        this.check('defending cancels that advantage', event.rolls.length === 1);
        const [breath] = battle.breathe(dragon);
        this.check('saves against fire are 2 lower', breath.hits[0].check.bonus === zawisza.dexterity - 2);
        this.check('the 2nd row can reach the dwarves in melee', meleeTargetsOf(kuba) === 'durgin,tolek');

        battle.wound(durgin, 999);
        this.check('one dwarf is enough for a crossfire', battle.isCrossfire());
        battle.wound(tolek, 999);
        this.check('the crossfire ends when both dwarves fall',
            !battle.isCrossfire() && battle.breathSaveBonus(zawisza) === zawisza.dexterity);

        battle = this.startDragonFight();
        zawisza = this.find(battle, 'zawisza');
        [dragon, durgin, tolek] = battle.monsters;
        battle.wound(dragon, 999);
        battle.dice.load([2]);
        event = battle.strike(durgin, durgin.weapons[0], zawisza);
        this.check('or when the dragon falls', !battle.isCrossfire() && event.rolls.length === 1);
        this.check('then everyone can reach the dwarves', meleeTargetsOf(zawisza) === 'durgin,tolek');
    }

    checkRingTest() {
        const lookAtRings = rolls => {
            const expedition = this.expeditionIn('oldGallery');
            const traitors = expedition.betray();
            const [dragon] = new Bestiary().createGroup('baron', 1);
            const battle = new DragonBattle(expedition.livingHeroes(), dragon, traitors, expedition.dice, false);
            battle.dice.load(rolls);
            return battle.start()[0];
        };
        const spotted = lookAtRings([11, 1]);
        this.check('every mercenary looks at the paw', spotted.type === 'rings' && spotted.entries.length === 2);
        this.check('one total of 12 is enough', spotted.hasSpottedRings);
        this.check('otherwise no one knows him', !lookAtRings([10, 10]).hasSpottedRings);
    }
}
