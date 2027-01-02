class MapChecks {
    constructor() {
        this.results = [];
        this.cityMap = new ClassicMap();
        this.newMaps = { poland: new PolandMap(), blackSea: new BlackSeaMap() };
    }

    check(description, passed) {
        this.results.push({ description: description, passed: passed });
    }

    isRejected(action) {
        try {
            action();
            return false;
        } catch (error) {
            return true;
        }
    }

    newHunt(humanSide = 'hunters', rulesetKind = 'new', cityMap = this.cityMap) {
        const ruleset = new Ruleset(rulesetKind);
        const characters = new CharacterCatalog(ruleset, cityMap.hunterKeys());
        return new Hunt(cityMap, characters.hunters.map(profile => new Combatant(profile)), new Combatant(characters.vampire), Math.random, humanSide, ruleset);
    }

    vampireHuntAt(turn, city) {
        const hunt = this.newHunt('vampire');
        hunt.submitLair('skopje');
        hunt.turn = turn;
        hunt.vampireCity = city;
        return hunt;
    }

    huntAt(turn, vampireCity, rulesetKind = 'new', cityMap = this.cityMap) {
        const hunt = this.newHunt('hunters', rulesetKind, cityMap);
        hunt.turn = turn;
        hunt.vampireCity = vampireCity;
        hunt.visits = { [vampireCity]: turn };
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: hunt.vampireCity });
        hunt.guide.choosePlot = () => null;
        return hunt;
    }

    fakeFight(hunt, standing, zombieCount = 0) {
        return { zombies: Array.from({ length: zombieCount }, () => ({ hp: 2 })), activeHunters: () => standing, bites: {}, scared: [] };
    }

    keysOf(hunters) {
        return hunters.map(hunter => hunter.key).join();
    }

    run() {
        this.checkMap();
        this.checkMovement();
        this.checkClues();
        this.checkFeeding();
        this.checkEncounters();
        this.checkPlots();
        this.checkGuards();
        this.checkDawn();
        this.checkEndings();
        this.checkWholeHunts();
        this.checkBites();
        this.checkSight();
        this.checkGuardSight();
        this.checkHumanVampire();
        this.checkComputerHunters();
        this.checkScares();
        this.checkThief();
        this.checkClassicRules();
        this.checkSightings();
        this.checkGarlic();
        this.checkNewMaps();
        this.checkZagloba();
        this.checkPolishGarlic();
        this.checkShips();
        this.checkAssassin();
    }

    checkSightings() {
        let hunt = this.huntAt(3, 'skopje');
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: hunt.turn === 4 ? 'belgrade' : 'novi-sad' });
        hunt.submitMoves({});
        this.check('no rumour before the night', hunt.heading === null);
        hunt.submitMoves({});
        const heard = hunt.journal.some(entry => entry.text === 'Rumours: the vampire was seen in Skopje. He is heading towards Belgrade.');
        this.check('at night a rumour names his city and where he is heading', heard && hunt.heading.from === 'skopje' && hunt.heading.to === 'belgrade');
        this.check('and marks both cities on the map', hunt.sightings.skopje === 3 && hunt.sightings.belgrade === 4);
        hunt.submitMoves({});
        this.check('the next rumour comes one turn later', hunt.heading.to === 'novi-sad' && hunt.heading.turn === 5);
        hunt.submitMoves({});
        this.check('no rumour at dawn, and none about a region', hunt.turn === 7 && hunt.heading.turn === 5 && hunt.rumour === null);
        const classic = this.huntAt(6, 'skopje', 'classic');
        classic.submitMoves({});
        this.check('Classic: a rumour names his region at dawn', classic.rumour === 'balkans' && classic.heading === null);
        const hunted = this.vampireHuntAt(6, 'skopje');
        hunted.submitVampireTurn({ feeds: false, city: 'skopje' });
        this.check('computer hunters never hear his exact city', hunted.rumour === 'balkans' && hunted.heading === null);
    }

    garlicAfterRandomFeasts() {
        const hunt = this.huntAt(17, 'nis');
        for (let feast = 0; feast < 5; feast += 1) {
            hunt.hangGarlicAround(this.pickRandom(this.cityMap.cities).key);
        }
        return hunt;
    }

    checkGarlic() {
        const hunt = this.huntAt(16, 'nis');
        hunt.turnedCities = { skopje: 5 };
        this.check('no garlic until 2 days after the feast', !hunt.hasGarlic('skopje') && hunt.vampireMoves().includes('skopje'));
        hunt.submitMoves({});
        this.check('then the vampire cannot enter the city', hunt.turn === 17 && hunt.garlicCities()[0] === 'skopje' && !hunt.vampireMoves().includes('skopje')
            && this.isRejected(() => hunt.playVampireNight({ feeds: false, city: 'skopje' })));
        this.check('nor flee there after a fight', !hunt.retreatOptions().includes('skopje'));
        this.check('the garlic lasts 20 turns', hunt.hasGarlic('skopje', 36) && !hunt.hasGarlic('skopje', 37));
        this.check('computer hunters do not look for him there', !('skopje' in hunt.hunterGuide.letVampireMove({ nis: 1 }, 17)));
        hunt.vampireCity = 'skopje';
        this.check('garlic does not drive him out if he is already inside', hunt.vampireMoves().includes('skopje'));
        const neighbours = hunt.garlicCities().slice(1);
        this.check('2 neighbouring cities hang garlic too', neighbours.length === 2 && neighbours.every(city => this.cityMap.roadNeighbours.skopje.includes(city) && hunt.garlic[city].end === 37));

        const enclosed = this.huntAt(17, 'odessa');
        enclosed.random = () => 0;
        ['bistrita', 'galati', 'tarnopol'].forEach(city => { enclosed.garlic[city] = { start: 10, end: 30 }; });
        enclosed.hangGarlicAround('iasi');
        this.check('a city hangs no garlic if that closes the last way out of another city', !enclosed.hasGarlic('iasi') && enclosed.hasGarlic('chernivtsi'));
        this.check('garlic never closes every road out of a city', Array.from({ length: 200 }, () => this.garlicAfterRandomFeasts())
            .every(crowded => this.cityMap.cities.every(city => this.cityMap.roadNeighbours[city.key].some(key => !crowded.hasGarlic(key)))));

        const classic = this.huntAt(17, 'nis', 'classic');
        classic.turnedCities = { skopje: 5 };
        classic.renewGarlic();
        this.check('Classic: there is no garlic', !classic.hasGarlic('skopje'));
    }

    checkClassicRules() {
        const hunt = this.huntAt(6, 'skopje', 'classic');
        const [vanHelsing, zdenek, holmwood] = hunt.hunters;
        this.check('Classic: hunters have 10, 16 and 12 HP, the vampire 45', [vanHelsing, zdenek, holmwood, hunt.vampire].map(character => character.maxHp).join() === '10,16,12,45');
        vanHelsing.changeHp(-5);
        zdenek.changeHp(-5);
        hunt.vampire.hp = 30;
        hunt.foughtToday.add('zdenek');
        hunt.submitMoves({});
        this.check('Classic: everyone who did not fight regenerates 10% at every dawn', vanHelsing.hp === 6 && zdenek.hp === 11 && hunt.vampire.hp === 34);
        const hungry = this.huntAt(5, 'skopje', 'classic');
        hungry.submitMoves({});
        this.check('Classic: a zombie rises even if he did not feed', hungry.zombieCount === 1);
        const sighted = this.huntAt(30, 'constanta', 'classic');
        this.check('Classic: the vampire sees every hunter', sighted.hunters.every(hunter => sighted.seesHunter(hunter)));
        sighted.turnedCities = { nis: 4, sofia: 5 };
        this.check('Classic: there is no thief', !sighted.canPlot('thief', sighted.hunters[0]) && sighted.thievesLeft() === 0);
        const fight = new Fight(sighted.hunters, sighted.vampire, true, 0, Math.random, sighted.ruleset);
        this.check('Classic: the vampire has no scare chip', !fight.chipKinds(sighted.vampire).includes('scare'));
        this.check('Classic: the peg deals the listed damage', fight.matrix.lookup(true, 'peg', 'strength').vampireLoss === 4);
        sighted.woundBitten({ bites: { zdenek: 3 } });
        this.check('Classic: bites do not bleed', sighted.hunters[1].bleedingPerTurn() === 0);
    }

    checkThief() {
        const hunt = this.huntWithPlotPoints();
        const [vanHelsing, zdenek] = hunt.hunters;
        this.check('no thief before turn 30', !hunt.canPlot('thief', vanHelsing));
        hunt.turn = 30;
        hunt.random = () => 0;
        hunt.startPlot({ kind: 'thief', hunterKey: 'van-helsing' });
        const robbedFight = new Fight([vanHelsing], hunt.vampire, true, 0, Math.random);
        this.check('the thief steals a valuable chip for good', robbedFight.copiesLeft(vanHelsing, 'crucifix') === 0 && robbedFight.copiesLeft(vanHelsing, 'holy-water') === 1);
        this.check('a thief costs no plot points', hunt.plotPoints() === 2);
        hunt.nextPlotTurn = 0;
        this.check('the second thief waits for turn 55', !hunt.canPlot('thief', zdenek));
        hunt.turn = 55;
        hunt.startPlot({ kind: 'thief', hunterKey: 'zdenek' });
        this.check('Zdenek can lose his peg', hunt.valuablesOf(zdenek).length === 0);
        hunt.nextPlotTurn = 0;
        hunt.lastPlotVictim = null;
        this.check('only two thieves per game', !hunt.canPlot('thief', vanHelsing) && hunt.thievesLeft() === 0);
    }

    checkScares() {
        const hunt = this.huntAt(3, 'craiova');
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: 'bucharest' });
        hunt.submitMoves({});
        this.check('the vampire can scare in 3 fights', hunt.scareFightsLeft === 3);
        hunt.scareFightsLeft = 0;
        const spent = new EncounterSetup(hunt).createFight(Math.random);
        this.check('no scare chip after 3 fights with scares', spent.copiesLeft(spent.vampire, 'scare') === 0);
        hunt.scareFightsLeft = 3;
        const fresh = new EncounterSetup(hunt).createFight(Math.random);
        this.check('two scare chips per fight', fresh.copiesLeft(fresh.vampire, 'scare') === 2);
        hunt.finishFight({ ...this.fakeFight(hunt, []), scared: ['zdenek', 'holmwood'] });
        this.check('a fight with two scares uses one of the 3 fights', hunt.scareFightsLeft === 2);
    }

    checkMap() {
        const cities = this.cityMap.cities;
        const regionSizes = Object.keys(this.cityMap.regions).map(region => cities.filter(city => city.region === region).length);
        this.check('there are 40 cities, 8 in each region', cities.length === 40 && regionSizes.join() === '8,8,8,8,8');
        this.check('there are 70 roads and 12 railways', this.cityMap.roads.length === 70 && this.cityMap.railways.length === 12);
        this.check('every city has 3 to 5 roads', Object.values(this.cityMap.roadNeighbours).every(list => list.length >= 3 && list.length <= 5));
        this.check('every city can be reached by road', Object.keys(this.cityMap.roadDistances('vienna')).length === 40);
        this.check('every railway has a curve', this.cityMap.railways.every(line => line.join('-') in this.cityMap.railwayBends));
    }

    checkMovement() {
        const byDay = this.cityMap.hunterMoves('vienna', false);
        const byNight = this.cityMap.hunterMoves('vienna', true);
        this.check('hunters go up to 2 roads or 1 railway by day', byDay.includes('budapest') && byDay.includes('krakow') && !byDay.includes('szeged'));
        this.check('hunters go up to 1 road by night', byNight.sort().join() === 'bratislava,brno,graz,praha,vienna');
        const hunt = this.huntAt(1, 'skopje');
        this.check('a hunter cannot go too far', this.isRejected(() => hunt.submitMoves({ 'van-helsing': 'skopje' })));
        hunt.submitMoves({ 'van-helsing': 'budapest' });
        this.check('a hunter arrives and the next turn begins', hunt.hunterCities['van-helsing'] === 'budapest' && hunt.turn === 2);
        this.check('the vampire sleeps by day', hunt.vampireCity === 'skopje');
        hunt.turn = 4;
        const firstNightMoves = hunt.vampireMoves();
        hunt.turn = 5;
        this.check('he flies 2 roads first, then walks 1', firstNightMoves.includes('belgrade') && !hunt.vampireMoves().includes('belgrade'));
        this.check('he starts at least 3 roads from every hunter', Array.from({ length: 30 }, () => this.newHunt())
            .every(fresh => this.cityMap.distanceToNearest(fresh.vampireCity, ['vienna', 'bucharest', 'lwow']) >= 3));
    }

    checkClues() {
        let hunt = this.huntAt(2, 'skopje');
        hunt.visits.brno = 1;
        hunt.submitMoves({ 'van-helsing': 'brno' });
        this.check('a hunter finds a fresh trail', hunt.sightings.brno === 1 && hunt.journal.some(entry => entry.kind === 'clue'));
        hunt = this.huntAt(9, 'skopje');
        hunt.visits.brno = 2;
        hunt.submitMoves({ 'van-helsing': 'brno' });
        this.check('a trail older than 6 turns is gone', !('brno' in hunt.sightings));
    }

    checkFeeding() {
        const hunt = this.huntAt(4, 'skopje');
        hunt.feed();
        this.check('a victim stays secret until dawn', 'skopje' in hunt.turnedCities && !('skopje' in hunt.knownVictims));
        hunt.vampireCity = 'nis';
        this.check('he feeds only once per night', !hunt.vampireCanFeed());
        hunt.turn = 6;
        hunt.submitMoves({});
        this.check('a victim is found at dawn', hunt.knownVictims.skopje === 4 && hunt.turn === 7);
        this.check('he cannot feed by day', !hunt.vampireCanFeed());
        hunt.turn = 10;
        this.check('he can feed again the next night', hunt.vampireCanFeed());
        hunt.vampireCity = 'skopje';
        this.check('he cannot feed twice in the same city', !hunt.vampireCanFeed());
        hunt.vampireCity = 'vienna';
        this.check('he cannot feed next to a hunter', !hunt.vampireCanFeed());
    }

    checkEncounters() {
        let hunt = this.huntAt(2, 'brno');
        const vanHelsing = hunt.hunters[0];
        hunt.submitMoves({ 'van-helsing': 'brno' });
        this.check('a hunter who finds him must fight', hunt.phase === 'fighting' && this.keysOf(hunt.encounter.hunters) === 'van-helsing');
        vanHelsing.hp = 0;
        hunt.finishFight(this.fakeFight(hunt, [], 1));
        this.check('a killed hunter is out for good', !hunt.activeHunters().includes(vanHelsing) && !hunt.movers().includes(vanHelsing) && vanHelsing.hp === 0);
        const distance = this.cityMap.roadDistances('brno')[hunt.vampireCity];
        this.check('the vampire slips 1 or 2 roads away', distance === 1 || distance === 2);
        this.check('surviving zombies stay with him', hunt.zombieCount === 1);
        hunt = this.huntAt(3, 'craiova');
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: 'bucharest' });
        hunt.submitMoves({});
        const ambushed = hunt.hunters[1];
        this.check('the vampire can attack a hunter by night', hunt.phase === 'fighting' && hunt.encounter.isAmbush);
        hunt.finishFight(this.fakeFight(hunt, []));
        this.check('a hunter who fled chooses a nearby city', hunt.phase === 'fleeing' && this.keysOf(hunt.movers()) === 'zdenek');
        this.check('a hunter who fled cannot stay', this.isRejected(() => hunt.submitFlight({})));
        hunt.submitFlight({ zdenek: 'ploiesti' });
        this.check('the other hunters still move after an attack', hunt.phase === 'moving' && hunt.turn === 4 && !hunt.movers().includes(ambushed) && hunt.movers().length === 2);
        this.check('he never hides in a hunter\'s city', hunt.huntersIn(hunt.vampireCity).length === 0);
    }

    huntWithPlotPoints() {
        const hunt = this.huntAt(8, 'skopje');
        hunt.turnedCities = { nis: 4, sofia: 5 };
        hunt.vampireDaySight = 99;
        hunt.vampireNightSight = 99;
        return hunt;
    }

    checkPlots() {
        let hunt = this.huntWithPlotPoints();
        let [vanHelsing, zdenek] = hunt.hunters;
        this.check('a false trail leads 4 to 6 roads away', this.isRejected(() => hunt.startPlot({ kind: 'false-trail', hunterKey: 'van-helsing', city: 'budapest' })));
        hunt.startPlot({ kind: 'false-trail', hunterKey: 'van-helsing', city: 'belgrade' });
        this.check('a lured hunter must take the fastest way', hunt.destinationsFor(vanHelsing).sort().join() === 'pecs,zagreb');
        this.check('only one plot can run at a time', !hunt.canPlot('false-trail', zdenek));
        hunt.submitMoves({});
        const isStillLured = hunt.isLured(vanHelsing);
        hunt.submitMoves({});
        this.check('a lured hunter is free on arrival', isStillLured && hunt.plot === null && hunt.hunterAt(vanHelsing) === 'belgrade');
        this.check('the next plot must wait 12 turns', hunt.nextPlotTurn === 20 && !hunt.canPlot('false-trail', zdenek));
        hunt.nextPlotTurn = 0;
        this.check('nobody is the victim twice in a row', !hunt.canPlot('false-trail', vanHelsing) && hunt.canPlot('false-trail', zdenek));
        this.check('a plot costs points', hunt.plotPoints() === 1 && !hunt.canPlot('corrupt-mayor', zdenek));

        hunt = this.huntWithPlotPoints();
        vanHelsing = hunt.hunters[0];
        this.check('he can corrupt a mayor only in a city he visited', !hunt.canPlot('corrupt-mayor', vanHelsing));
        hunt.visits.vienna = 1;
        hunt.startPlot({ kind: 'corrupt-mayor', hunterKey: 'van-helsing' });
        this.check('a prisoner cannot move or be attacked', !hunt.movers().includes(vanHelsing) && hunt.huntersIn('vienna').length === 0);
        for (let turn = 0; turn < 3; turn += 1) {
            hunt.submitMoves({});
        }
        const isStillInJail = hunt.inJail(vanHelsing);
        hunt.submitMoves({});
        this.check('an arrest lasts 4 turns', isStillInJail && !hunt.inJail(vanHelsing) && hunt.turn === 12);

        hunt = this.huntWithPlotPoints();
        hunt.visits.vienna = 1;
        hunt.hunterCities.zdenek = 'brno';
        hunt.startPlot({ kind: 'corrupt-mayor', hunterKey: 'van-helsing' });
        hunt.submitMoves({ zdenek: 'vienna' });
        this.check('another hunter frees the prisoner', hunt.plot === null && hunt.movers().length === 3);
    }

    meetGuard(chips) {
        const hunt = this.huntAt(8, 'skopje');
        hunt.guards = { brno: 2 };
        hunt.submitMoves({ 'van-helsing': 'brno' });
        const fight = this.playGuardFight(hunt, () => chips);
        return { hunt, fight, hunter: hunt.hunters[0] };
    }

    playGuardFight(hunt, choosePlan) {
        const setup = new GuardSetup(hunt);
        const fight = setup.createFight(Math.random);
        const plans = Object.fromEntries(fight.activeHunters().map(hunter => [hunter.key, choosePlan(fight, hunter)]));
        fight.startClash(plans, setup.createMind(fight, Math.random).planClash());
        while (fight.clashIsRunning()) {
            fight.playAction();
        }
        return fight;
    }

    checkGuards() {
        const sword = this.meetGuard(['sword', 'knife', 'knife']);
        this.check('a hunter must fight the zombie in a guarded city', sword.hunt.encounter.kind === 'guard' && sword.hunt.knownGuards.has('brno'));
        this.check('a sword destroys a guard at once', sword.fight.outcome === 'guard-destroyed' && sword.hunter.hp === 9);
        sword.hunt.finishFight(sword.fight);
        this.check('a destroyed guard is gone', sword.hunt.servantCount() === 0 && sword.hunt.knownGuards.size === 0 && sword.hunt.turn === 9);
        const knife = this.meetGuard(['knife', 'knife', 'knife']);
        this.check('a knife needs two hits', knife.fight.outcome === 'guard-destroyed' && knife.hunter.hp === 8);
        const crucifix = this.meetGuard(['crucifix', 'hunter-dodge', 'hunter-dodge']);
        crucifix.hunt.finishFight(crucifix.fight);
        this.check('crucifix and dodge are safe, but the guard stays', crucifix.hunter.hp === 10 && crucifix.hunt.guards.brno === 2 && crucifix.hunt.knownGuards.has('brno'));
        const escape = this.meetGuard(['hunter-escape', 'knife', 'knife']);
        escape.hunt.finishFight(escape.fight);
        this.check('a hunter can run from a guard', escape.hunt.phase === 'fleeing' && escape.hunter.hp === 10);

        let hunt = this.huntAt(4, 'skopje');
        hunt.zombieCount = 1;
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: 'nis', leavesGuard: true });
        hunt.playVampireNight();
        this.check('the vampire can leave a guard behind', hunt.guards.skopje === 2 && hunt.zombieCount === 0 && !hunt.knownGuards.has('skopje'));
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: 'skopje' });
        hunt.playVampireNight();
        this.check('a guard joins him again when he returns', hunt.zombieCount === 1 && hunt.servantCount() === 1);

        hunt = this.huntAt(10, 'skopje');
        hunt.zombieCount = 2;
        hunt.guards = { brno: 2 };
        hunt.submitMoves({});
        this.check('guards count towards his 3 zombies', hunt.servantCount() === 3);

        hunt = this.huntAt(8, 'budapest');
        hunt.hunterCities.zdenek = 'szeged';
        hunt.guards = { brno: 2 };
        hunt.submitMoves({ 'van-helsing': 'brno', zdenek: 'budapest' });
        hunt.finishFight(this.playGuardFight(hunt, () => ['sword', 'knife', 'knife']));
        this.check('a guard fight and a vampire fight can share a turn', hunt.phase === 'fighting' && hunt.encounter.kind === 'vampire' && hunt.turn === 8);
    }

    checkDawn() {
        const hunt = this.huntAt(6, 'skopje');
        hunt.hunters.forEach(hunter => { hunter.changeHp(-5); hunter.allowHealing(3); });
        hunt.vampire.hp = 20;
        hunt.vampire.allowHealing(3);
        hunt.submitMoves({});
        this.check('no healing on the 1st and 2nd dawn', hunt.hunters.every(hunter => hunter.hp === hunter.maxHp - 5) && hunt.vampire.hp === 20);
        const healing = this.huntAt(18, 'skopje');
        const [vanHelsing, zdenek, holmwood] = healing.hunters;
        vanHelsing.changeHp(-3);
        zdenek.changeHp(-8);
        holmwood.changeHp(-12);
        healing.hunters.forEach(hunter => hunter.allowHealing(3));
        holmwood.infected = true;
        healing.vampire.hp = 20;
        healing.vampire.allowHealing(3);
        healing.submitMoves({});
        this.check('every 3rd dawn the most hurt hunter heals 1 HP', zdenek.hp === 17 && vanHelsing.hp === 7);
        this.check('an infected hunter misses that healing', holmwood.hp === 8 && !holmwood.infected);
        this.check('every 3rd dawn the vampire heals 1 HP', healing.vampire.hp === 21);
        const combatant = new Combatant(new CharacterCatalog().vampire);
        combatant.hp = 40;
        combatant.allowHealing(3);
        const healed = [1, 1, 1, 1].map(() => combatant.heal(1)).join();
        this.check('at most 3 HP heal after a fight', healed === '1,1,1,0' && combatant.hp === 43);
        combatant.hp = combatant.maxHp - 1;
        combatant.allowHealing(3);
        this.check('healing never reaches full HP', combatant.heal(1) === 0 && combatant.hp === combatant.maxHp - 1);
        const untouched = new Combatant(new CharacterCatalog().vampire);
        untouched.hp = 30;
        this.check('no healing without a fight', untouched.heal(1) === 0);
        const later = this.huntAt(5, 'skopje');
        later.turnedCities.sarajevo = 3;
        later.submitMoves({});
        this.check('a zombie joins him after the 5th turn if he fed', later.zombieCount === 1);
        const hungry = this.huntAt(10, 'skopje');
        hungry.turnedCities.sarajevo = 5;
        hungry.submitMoves({});
        this.check('no zombie rises if he did not feed in those 5 turns', hungry.zombieCount === 0);
    }

    checkEndings() {
        let hunt = this.huntAt(60, 'skopje');
        hunt.submitMoves({});
        this.check('the vampire wins after 10 days', hunt.phase === 'over' && hunt.result === 'time-up');
        hunt = this.huntAt(4, 'skopje');
        ['nis', 'sofia', 'plovdiv', 'varna', 'craiova'].forEach(city => {
            hunt.turnedCities[city] = 1;
        });
        hunt.feed();
        this.check('the vampire wins with 6 turned cities', hunt.result === 'cities-turned' && !hunt.huntersWon());
        hunt = this.huntAt(2, 'brno');
        hunt.submitMoves({ 'van-helsing': 'brno' });
        hunt.hunters.forEach(hunter => hunter.changeHp(-hunter.hp));
        hunt.finishFight(this.fakeFight(hunt, []));
        this.check('the vampire wins when all hunters are dead', hunt.phase === 'over' && hunt.result === 'hunters-dead');
        hunt = this.huntAt(2, 'brno');
        hunt.submitMoves({ 'van-helsing': 'brno' });
        hunt.vampire.hp = 0;
        hunt.finishFight(this.fakeFight(hunt, []));
        this.check('the hunters win when he dies', hunt.phase === 'over' && hunt.huntersWon());
    }

    randomDestinations(hunt) {
        return Object.fromEntries(hunt.movers().map(hunter => {
            const options = hunt.destinationsFor(hunter);
            return [hunter.key, options[Math.floor(Math.random() * options.length)]];
        }));
    }

    randomPlan(fight, hunter) {
        const kinds = fight.availableChips(hunter);
        const first = Math.floor(Math.random() * (kinds.length - 2));
        return kinds.slice(first, first + 3);
    }

    playRandomHunt(cityMap = this.cityMap, rulesetKind = 'new') {
        const hunt = this.newHunt('hunters', rulesetKind, cityMap);
        while (hunt.phase !== 'over') {
            if (hunt.phase === 'moving') {
                hunt.submitMoves(this.randomDestinations(hunt));
            } else if (hunt.phase === 'fleeing') {
                hunt.submitFlight(this.randomDestinations(hunt));
            } else if (hunt.encounter.kind === 'guard') {
                hunt.finishFight(this.playGuardFight(hunt, (fight, hunter) => this.randomPlan(fight, hunter)));
            } else {
                this.finishRandomFight(hunt);
            }
        }
        return hunt.turn;
    }

    checkWholeHunts() {
        this.check('60 random hunts finish without breaking a rule', !this.isRejected(() => {
            for (let attempt = 0; attempt < 60; attempt += 1) {
                this.playRandomHunt();
            }
        }));
    }

    checkSight() {
        const hunt = this.huntAt(4, 'brno');
        hunt.turnedCities = { nis: 4, sofia: 5 };
        const [vanHelsing, zdenek, holmwood] = hunt.hunters;
        this.check('at night the vampire sees hunters up to 3 roads away', hunt.seesHunter(vanHelsing) && hunt.seesHunter(holmwood) && !hunt.seesHunter(zdenek)
            && this.keysOf(hunt.visibleHunters()) === 'van-helsing,holmwood');
        this.check('he plots only against hunters he sees', hunt.canPlot('false-trail', vanHelsing) && !hunt.canPlot('false-trail', zdenek));
        hunt.turn = 8;
        this.check('by day he sees only 1 road away', hunt.seesHunter(vanHelsing) && !hunt.seesHunter(holmwood));
        hunt.turn = 9;
        hunt.spotGuards();
        this.check('hunters never spot the vampire himself', !('brno' in hunt.sightings));
        hunt.vampireCity = 'targu-mures';
        this.check('the computer vampire ignores hunters out of sight', hunt.visibleHunters().length === 0 && hunt.guide.roadsToHunters('targu-mures') === Infinity);
    }

    checkGuardSight() {
        const hunt = this.huntAt(7, 'skopje');
        hunt.guards = { brno: 2, pecs: 2 };
        hunt.spotGuards();
        this.check('by day hunters see guards 1 road away', hunt.knownGuards.has('brno') && !hunt.knownGuards.has('pecs'));
        delete hunt.guards.brno;
        hunt.spotGuards();
        this.check('and see when a guard is gone', !hunt.knownGuards.has('brno'));
        hunt.guards.brno = 2;
        hunt.turn = 4;
        hunt.spotGuards();
        this.check('but not at night', !hunt.knownGuards.has('brno'));
    }

    checkBites() {
        const hunt = this.huntAt(2, 'skopje');
        const zdenek = hunt.hunters[1];
        const biteFight = bites => ({ ...this.fakeFight(hunt, [zdenek]), bites: { zdenek: bites } });
        const fightAgain = bites => {
            hunt.phase = 'fighting';
            hunt.encounter = { kind: 'vampire', city: 'skopje', hunters: [zdenek], isAmbush: true };
            hunt.finishFight(biteFight(bites));
        };
        const hpEachTurn = [];
        const playTurn = () => {
            hunt.turn += 1;
            hunt.foughtThisTurn.clear();
            hunt.bleedHunters();
            hpEachTurn.push(zdenek.hp);
        };
        fightAgain(3);
        playTurn();
        playTurn();
        fightAgain(1);
        playTurn();
        playTurn();
        playTurn();
        this.check('each bite makes a hunter bleed 1 HP a turn, and wounds add up', hpEachTurn.join() === '23,22,20,20,20');
        const priestHunt = this.huntAt(2, 'skopje');
        const vanHelsing = priestHunt.hunters[0];
        priestHunt.phase = 'fighting';
        priestHunt.encounter = { kind: 'vampire', city: 'skopje', hunters: [vanHelsing], isAmbush: true };
        priestHunt.finishFight({ ...this.fakeFight(priestHunt, [vanHelsing]), bites: { 'van-helsing': 3 } });
        this.check('Van Helsing bleeds 1 turn longer: 3 bites, 4 turns', vanHelsing.wounds.join() === '4');
        zdenek.hp = 1;
        zdenek.addWound(2);
        hunt.bleedHunters();
        this.check('a hunter can bleed to death', !zdenek.isAlive() && hunt.livingHunters().length === 2);
    }

    checkHumanVampire() {
        let hunt = this.newHunt('vampire');
        this.check('a human vampire chooses his lair', hunt.phase === 'lair' && this.isRejected(() => hunt.submitLair('brno')));
        hunt.submitLair('skopje');
        this.check('then it is his turn', hunt.phase === 'vampire' && hunt.turn === 1 && hunt.vampireCity === 'skopje');
        hunt.submitVampireTurn({ feeds: false, city: 'nis' });
        this.check('a human vampire must sleep by day', hunt.vampireCity === 'skopje' && hunt.turn === 2);

        hunt = this.vampireHuntAt(4, 'skopje');
        hunt.submitVampireTurn({ feeds: true });
        this.check('a human vampire can feed by night', hunt.turnedCities.skopje === 4 && hunt.phase === 'vampire' && hunt.turn === 5);

        hunt = this.vampireHuntAt(4, 'skopje');
        const zdenek = hunt.hunters[1];
        hunt.hunterCities.zdenek = 'nis';
        hunt.submitVampireTurn({ feeds: false, city: 'nis', leavesGuard: false });
        this.check('a human vampire can attack a hunter', hunt.phase === 'fighting' && hunt.encounter.isAmbush);
        hunt.finishFight(this.fakeFight(hunt, [zdenek]));
        this.check('after a fight he chooses where to flee', hunt.phase === 'retreating' && this.isRejected(() => hunt.submitRetreat('nis')));
        hunt.submitRetreat('sofia');
        this.check('then the other hunters move', hunt.vampireCity === 'sofia' && hunt.phase === 'vampire' && hunt.turn === 5);

        hunt = this.vampireHuntAt(2, 'skopje');
        hunt.guards = { brno: 2 };
        hunt.hunterGuide.chooseMoves = () => ({ 'van-helsing': 'brno' });
        hunt.submitVampireTurn(null);
        this.check('computer hunters fight guards by themselves', hunt.servantCount() === 0 && hunt.hunters[0].hp === 9 && hunt.phase === 'vampire');
    }

    checkComputerHunters() {
        let hunt = this.vampireHuntAt(2, 'skopje');
        hunt.chronicle = {};
        hunt.sightings = { skopje: 1 };
        this.check('hunters know a sleeping vampire has not moved', hunt.hunterGuide.estimateOdds().skopje === 1);
        hunt.turn = 4;
        const odds = hunt.hunterGuide.estimateOdds();
        const nearby = this.cityMap.citiesWithin('skopje', 2);
        this.check('by night they search up to 2 roads around', Object.keys(odds).every(city => nearby.includes(city)) && odds.skopje < 1);
        hunt.chronicle = { 3: { hunterCities: [], region: 'black-sea' } };
        hunt.sightings = {};
        hunt.turn = 3;
        this.check('a rumour narrows their search', Object.keys(hunt.hunterGuide.estimateOdds()).every(city => this.cityMap.find(city).region === 'black-sea'));
        hunt = this.vampireHuntAt(2, 'skopje');
        const before = JSON.stringify(hunt.hunterGuide.estimateOdds());
        hunt.vampireCity = 'sarajevo';
        this.check('they do not peek at where he really is', JSON.stringify(hunt.hunterGuide.estimateOdds()) === before);
        this.check('30 hunts by computer hunters finish without breaking a rule', !this.isRejected(() => {
            for (let attempt = 0; attempt < 30; attempt += 1) {
                this.playRandomVampire();
            }
        }));
    }

    pickRandom(items) {
        return items[Math.floor(Math.random() * items.length)];
    }

    playRandomVampire(cityMap = this.cityMap, rulesetKind = 'new') {
        const hunt = this.newHunt('vampire', rulesetKind, cityMap);
        hunt.submitLair(this.pickRandom(hunt.lairs()));
        while (hunt.phase !== 'over') {
            if (hunt.phase === 'vampire') {
                hunt.startPlot(hunt.guide.choosePlot());
                const feeds = hunt.vampireCanFeed() && Math.random() < 0.5;
                const city = hunt.isNight() ? this.pickRandom(hunt.vampireMoves()) : null;
                hunt.submitVampireTurn({ feeds: feeds, city: city, leavesGuard: hunt.canLeaveGuard() });
            } else if (hunt.phase === 'retreating') {
                hunt.submitRetreat(this.pickRandom(hunt.retreatOptions()));
            } else {
                this.finishRandomFight(hunt);
            }
        }
    }

    finishRandomFight(hunt) {
        hunt.encounter.hunters.forEach(hunter => hunter.changeHp(-Math.floor(Math.random() * 5)));
        hunt.vampire.changeHp(-Math.floor(Math.random() * 7));
        hunt.finishFight(this.fakeFight(hunt, hunt.encounter.hunters.filter(hunter => hunter.isAlive() && Math.random() < 0.7)));
    }

    checkNewMaps() {
        const { poland, blackSea } = this.newMaps;
        this.check('Poland has 16 cities, 4 on each side of the world', poland.cities.length === 16
            && Object.keys(poland.regions).every(region => poland.cities.filter(city => city.region === region).length === 4));
        this.check('the Black Sea has 23 cities', blackSea.cities.length === 23 && new Set(blackSea.cities.map(city => city.key)).size === 23);
        for (const map of [poland, blackSea]) {
            const links = [...map.roads, ...map.railways, ...map.seaRoutes];
            const bends = [[map.roadBends, map.roads], [map.railwayBends, map.railways], [map.seaBends, map.seaRoutes]];
            this.check(`${map.name}: every city can be reached by road`, Object.keys(map.roadDistances(map.cities[0].key)).length === map.cities.length);
            this.check(`${map.name}: every city has 2 to 5 roads`, Object.values(map.roadNeighbours).every(list => list.length >= 2 && list.length <= 5));
            this.check(`${map.name}: every city belongs to a region`, map.cities.every(city => city.region in map.regions));
            this.check(`${map.name}: no link is listed twice`, new Set(links.map(link => [...link].sort().join())).size === links.length);
            this.check(`${map.name}: every bend belongs to a link`, bends.every(([bend, lines]) => Object.keys(bend).every(key => lines.some(line => line.join('-') === key))));
            this.check(`${map.name}: the vampire has at least 6 lairs to choose from`, this.newHunt('vampire', 'new', map).lairs().length >= 6);
            for (const rulesetKind of ['new', 'classic']) {
                this.check(`${map.name}, ${rulesetKind} rules: 60 hunts finish without breaking a rule`, !this.isRejected(() => {
                    for (let attempt = 0; attempt < 30; attempt += 1) {
                        this.playRandomHunt(map, rulesetKind);
                        this.playRandomVampire(map, rulesetKind);
                    }
                }));
            }
        }
    }

    zaglobaHunt(turn, vampireCity = 'szczecin') {
        const hunt = this.huntAt(turn, vampireCity, 'new', this.newMaps.poland);
        hunt.random = () => 0.1;
        return { hunt, zagloba: hunt.hunters[2] };
    }

    checkZagloba() {
        const classicRules = this.newHunt('hunters', 'classic', this.newMaps.poland);
        let { hunt, zagloba } = this.zaglobaHunt(4);
        this.check('Zagłoba replaces Holmwood and has twice his HP', this.keysOf(hunt.hunters) === 'van-helsing,zdenek,zagloba' && zagloba.maxHp === 40 && classicRules.hunters[2].maxHp === 24);
        this.check('he hunts on the 1st turn of the night', hunt.activeHunters().includes(zagloba));
        hunt.submitMoves({});
        this.check('on the 2nd he may join a feast', hunt.turn === 5 && hunt.isFeasting(zagloba) && !hunt.movers().includes(zagloba)
            && hunt.journal.some(entry => entry.text === 'Onufry Zagłoba joined a feast in Warsaw, and currently cannot take part in the hunt.'));
        hunt.vampireCity = 'warsaw';
        this.check('a feasting hunter does not stop the vampire', hunt.huntersIn('warsaw').length === 0 && hunt.vampireCanFeed());
        hunt.vampireCity = 'szczecin';
        hunt.submitMoves({});
        const feastsOnThirdTurn = hunt.turn === 6 && hunt.isFeasting(zagloba);
        hunt.submitMoves({});
        this.check('the feast lasts until dawn', feastsOnThirdTurn && hunt.turn === 7 && !hunt.isFeasting(zagloba) && hunt.movers().includes(zagloba));
        ({ hunt, zagloba } = this.zaglobaHunt(4));
        hunt.random = () => 0.2;
        hunt.submitMoves({});
        this.check('4 nights out of 5 he stays sober', !hunt.isFeasting(zagloba));
        ({ hunt, zagloba } = this.zaglobaHunt(8));
        hunt.turnedCities = { gorzow: 4, poznan: 5 };
        hunt.vampireDaySight = 99;
        hunt.visits.warsaw = 1;
        this.check('no false trail misleads Zagłoba', !hunt.canPlot('false-trail', zagloba) && hunt.canPlot('false-trail', hunt.hunters[0]));
        this.check('but a corrupt mayor can jail him', hunt.canPlot('corrupt-mayor', zagloba));
    }

    checkPolishGarlic() {
        const hunt = this.huntAt(16, 'szczecin', 'new', this.newMaps.poland);
        hunt.turnedCities = { opole: 11, gorzow: 5 };
        hunt.submitMoves({});
        this.check('Poland: the 1st victim hangs no garlic', hunt.turn === 17 && hunt.garlicCities().length === 0);
        hunt.turn = 22;
        hunt.submitMoves({});
        this.check('Poland: later only the city of the kill hangs garlic', hunt.turn === 23 && hunt.garlicCities().join() === 'opole');
    }

    checkShips() {
        const map = this.newMaps.blackSea;
        const hunt = this.huntAt(1, 'konya', 'new', map);
        this.check('by day hunters sail from port to port', hunt.destinationsFor(hunt.hunters[2]).includes('batumi') && map.isPort('batumi') && !map.isPort('ankara'));
        hunt.submitMoves({ 'assassin': 'batumi' });
        this.check('a hunter arrives by ship', hunt.hunterCities.assassin === 'batumi');
        const sailor = this.huntAt(4, 'constantinople', 'new', map);
        sailor.hunterCities.assassin = 'konya';
        this.check('no ships sail at night', !map.hunterMoves('constantinople', true).includes('batumi'));
        this.check('the vampire cannot sail', !sailor.vampireMoves().includes('batumi') && !sailor.vampireMoves().includes('sevastopol')
            && this.isRejected(() => sailor.playVampireNight({ feeds: false, city: 'batumi' })));
    }

    assassinFight(hunters, zombieCount = 0) {
        const vampire = new Combatant(new CharacterCatalog().vampire);
        return new Fight(hunters, vampire, true, zombieCount, () => 0.5);
    }

    checkAssassin() {
        const hunt = this.huntAt(4, 'yerevan', 'new', this.newMaps.blackSea);
        const [vanHelsing, , assassin] = hunt.hunters;
        this.check('the Assassin walks 2 roads at night, others 1', hunt.destinationsFor(assassin).includes('bursa')
            && hunt.destinationsFor(vanHelsing).every(city => this.newMaps.blackSea.roadDistances('bucharest')[city] <= 1));
        const planFor = (chips, targets) => chips.map((chip, step) => ({ chip: chip, targets: targets[step] }));
        let fight = this.assassinFight([vanHelsing, assassin]);
        const hunterPlans = { 'van-helsing': ['knife', 'knife', 'knife'], 'assassin': ['knife', 'knife', 'knife'] };
        this.check('he cannot be a target of the first hit', this.isRejected(() => fight.startClash(hunterPlans, planFor(['claw', 'claw', 'claw'], [['assassin'], ['assassin'], ['assassin']]))));
        fight.startClash(hunterPlans, planFor(['bats', 'claw', 'claw'], [['van-helsing'], ['assassin'], ['assassin']]));
        fight.playAction();
        const isUnhurt = assassin.hp === assassin.maxHp;
        fight.playAction();
        this.check('even bats miss him in the first action, later attacks do not', isUnhurt && assassin.hp < assassin.maxHp);
        assassin.restore();
        fight = this.assassinFight([assassin]);
        fight.startClash({ assassin: ['knife', 'knife', 'knife'] }, planFor(['claw', 'claw', 'claw'], [[], ['assassin'], ['assassin']]));
        fight.playAction();
        this.check('the first blow against a lone Assassin hits nobody', assassin.hp === assassin.maxHp);
        assassin.restore();
        fight = this.assassinFight([assassin], 1);
        fight.placeZombies(['assassin']);
        fight.startClash({ assassin: ['sneak-attack', 'knife', 'knife'] }, planFor(['vampire-dodge', 'claw', 'claw'], [[], ['assassin'], ['assassin']]));
        const sneakAttack = fight.playAction();
        this.check('neither a zombie nor a dodge blocks the sneak attack', sneakAttack.vampireLoss === 5 && fight.copiesLeft(assassin, 'sneak-attack') === 0);
        this.check('nobody else has a sneak attack', new CharacterCatalog().allHunters.filter(hunter => new ChipCatalog().chipsFor(hunter).some(chip => chip.key === 'sneak-attack')).length === 1);
        this.check('computer fights with the Assassin finish without breaking a rule', !this.isRejected(() => {
            for (const humanSide of ['hunters', 'vampire', 'hunters', 'vampire', 'hunters', 'vampire']) {
                this.playComputerFight(humanSide);
            }
        }));
    }

    playComputerFight(humanSide) {
        const hunters = this.newHunt('hunters', 'new', this.newMaps.blackSea).hunters.slice(humanSide === 'vampire' ? 1 : 2);
        const fight = this.assassinFight(hunters, 1);
        const vampireMind = new VampireMind(fight, Math.random);
        const hunterMind = new HunterMind(fight, Math.random);
        while (!fight.outcome) {
            vampireMind.placeZombies();
            fight.startClash(hunterMind.planHunters(), vampireMind.planClash());
            while (fight.clashIsRunning()) {
                fight.playAction();
            }
        }
    }

    summary() {
        const failures = this.results.filter(result => !result.passed);
        const header = `Map checks passed: ${this.results.length - failures.length} of ${this.results.length}`;
        return [header, ...failures.map(failure => `FAILED: ${failure.description}`)].join('\n');
    }
}

const mapChecks = new MapChecks();
mapChecks.run();
const ruleChecks = document.getElementById('rule-checks');
ruleChecks.textContent = mapChecks.summary();
ruleChecks.classList.toggle('failed', mapChecks.results.some(result => !result.passed));
