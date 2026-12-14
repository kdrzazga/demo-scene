class MapChecks {
    constructor() {
        this.results = [];
        this.cityMap = new CityMap();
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

    newHunt(humanSide = 'hunters') {
        const characters = new CharacterCatalog();
        return new Hunt(this.cityMap, characters.hunters.map(profile => new Combatant(profile)), new Combatant(characters.vampire), Math.random, humanSide);
    }

    vampireHuntAt(turn, city) {
        const hunt = this.newHunt('vampire');
        hunt.submitLair('skopje');
        hunt.turn = turn;
        hunt.vampireCity = city;
        return hunt;
    }

    huntAt(turn, vampireCity) {
        const hunt = this.newHunt();
        hunt.turn = turn;
        hunt.vampireCity = vampireCity;
        hunt.visits = { [vampireCity]: turn };
        hunt.guide.chooseNightAction = () => ({ feeds: false, city: hunt.vampireCity });
        hunt.guide.choosePlot = () => null;
        return hunt;
    }

    fakeFight(hunt, standing, zombieCount = 0) {
        return { zombies: Array.from({ length: zombieCount }, () => ({ hp: 2 })), activeHunters: () => standing };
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
        this.checkHumanVampire();
        this.checkComputerHunters();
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
        this.check('a hunter who fled chooses a nearby city', hunt.phase === 'fleeing' && this.keysOf(hunt.movers()) === 'billy');
        this.check('a hunter who fled cannot stay', this.isRejected(() => hunt.submitFlight({})));
        hunt.submitFlight({ billy: 'ploiesti' });
        this.check('the other hunters still move after an attack', hunt.phase === 'moving' && hunt.turn === 4 && !hunt.movers().includes(ambushed) && hunt.movers().length === 2);
        this.check('he never hides in a hunter\'s city', hunt.huntersIn(hunt.vampireCity).length === 0);
    }

    huntWithPlotPoints() {
        const hunt = this.huntAt(8, 'skopje');
        hunt.turnedCities = { nis: 4, sofia: 5 };
        return hunt;
    }

    checkPlots() {
        let hunt = this.huntWithPlotPoints();
        let [vanHelsing, billy] = hunt.hunters;
        this.check('a false trail leads 4 to 6 roads away', this.isRejected(() => hunt.startPlot({ kind: 'false-trail', hunterKey: 'van-helsing', city: 'budapest' })));
        hunt.startPlot({ kind: 'false-trail', hunterKey: 'van-helsing', city: 'belgrade' });
        this.check('a lured hunter must take the fastest way', hunt.destinationsFor(vanHelsing).sort().join() === 'pecs,zagreb');
        this.check('only one plot can run at a time', !hunt.canPlot('false-trail', billy));
        hunt.submitMoves({});
        const isStillLured = hunt.isLured(vanHelsing);
        hunt.submitMoves({});
        this.check('a lured hunter is free on arrival', isStillLured && hunt.plot === null && hunt.hunterAt(vanHelsing) === 'belgrade');
        this.check('the next plot must wait 12 turns', hunt.nextPlotTurn === 20 && !hunt.canPlot('false-trail', billy));
        hunt.nextPlotTurn = 0;
        this.check('nobody is the victim twice in a row', !hunt.canPlot('false-trail', vanHelsing) && hunt.canPlot('false-trail', billy));
        this.check('a plot costs points', hunt.plotPoints() === 1 && !hunt.canPlot('corrupt-mayor', billy));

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
        hunt.hunterCities.billy = 'brno';
        hunt.startPlot({ kind: 'corrupt-mayor', hunterKey: 'van-helsing' });
        hunt.submitMoves({ billy: 'vienna' });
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
        hunt.hunterCities.billy = 'szeged';
        hunt.guards = { brno: 2 };
        hunt.submitMoves({ 'van-helsing': 'brno', billy: 'budapest' });
        hunt.finishFight(this.playGuardFight(hunt, () => ['sword', 'knife', 'knife']));
        this.check('a guard fight and a vampire fight can share a turn', hunt.phase === 'fighting' && hunt.encounter.kind === 'vampire' && hunt.turn === 8);
    }

    checkDawn() {
        const hunt = this.huntAt(6, 'skopje');
        const [vanHelsing, billy, holmwood] = hunt.hunters;
        hunt.hunters.forEach(hunter => hunter.changeHp(-5));
        hunt.vampire.hp = 20;
        hunt.foughtToday.add('billy');
        holmwood.infected = true;
        hunt.submitMoves({});
        this.check('at dawn hunters regain 1 HP and the vampire 4', vanHelsing.hp === 6 && hunt.vampire.hp === 24);
        this.check('no regeneration after a fight or rats', billy.hp === 11 && holmwood.hp === 7 && !holmwood.infected);
        this.check('a rumour names his region at dawn', hunt.rumour === 'balkans');
        const later = this.huntAt(5, 'skopje');
        later.submitMoves({});
        this.check('a zombie joins him after the 5th turn', later.zombieCount === 1);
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

    playRandomHunt() {
        const hunt = this.newHunt();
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
        const billy = hunt.hunters[1];
        hunt.hunterCities.billy = 'nis';
        hunt.submitVampireTurn({ feeds: false, city: 'nis', leavesGuard: false });
        this.check('a human vampire can attack a hunter', hunt.phase === 'fighting' && hunt.encounter.isAmbush);
        hunt.finishFight(this.fakeFight(hunt, [billy]));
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

    playRandomVampire() {
        const hunt = this.newHunt('vampire');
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
