class Hunt {
    constructor(cityMap, hunters, vampire, random) {
        this.cityMap = cityMap;
        this.hunters = hunters;
        this.vampire = vampire;
        this.random = random;
        this.turnsPerDay = 6;
        this.dayTurns = 3;
        this.lastTurn = 60;
        this.citiesToTurn = 6;
        this.trailMemory = 6;
        this.zombieInterval = 5;
        this.maxZombies = 3;
        this.regenerationShare = 0.1;
        this.dawnsBetweenRumours = 1;
        this.plotCosts = { 'false-trail': 1, 'corrupt-mayor': 2 };
        this.arrestTurns = 4;
        this.turnsBetweenPlots = 12;
        this.lureRange = { nearest: 4, farthest: 6 };
        this.guardMaxHp = 2;
        this.startDistance = 3;
        this.turn = 0;
        this.phase = 'moving';
        this.result = null;
        this.encounter = null;
        this.zombieCount = 0;
        this.journal = [];
        this.turnedCities = {};
        this.knownVictims = {};
        this.sightings = {};
        this.rumour = null;
        this.plot = null;
        this.plotPointsSpent = 0;
        this.nextPlotTurn = 0;
        this.lastPlotVictim = null;
        this.guards = {};
        this.knownGuards = new Set();
        this.foughtThisTurn = new Set();
        this.foughtToday = new Set();
        this.fleeingKeys = new Set();
        this.fedTonight = false;
        this.hunterCities = { 'van-helsing': 'vienna', 'billy': 'bucharest', 'holmwood': 'lwow' };
        this.vampireCity = this.chooseLair();
        this.visits = { [this.vampireCity]: 0 };
        this.guide = new VampireGuide(this);
        this.record('The hunt begins. The vampire is hiding in one of the cities.');
        this.nextTurn();
    }

    chooseLair() {
        const hunterCities = Object.values(this.hunterCities);
        const lairs = this.cityMap.cities.map(city => city.key)
            .filter(key => this.cityMap.distanceToNearest(key, hunterCities) >= this.startDistance);
        return lairs[Math.floor(this.random() * lairs.length)];
    }

    record(text, kind = 'news') {
        this.journal.push({ turn: this.turn, text: text, kind: kind });
    }

    cityName(key) {
        return this.cityMap.find(key).name;
    }

    dayNumber() {
        return Math.ceil(this.turn / this.turnsPerDay);
    }

    turnOfDay() {
        return (this.turn - 1) % this.turnsPerDay;
    }

    isNight() {
        return this.turnOfDay() >= this.dayTurns;
    }

    isLastTurnOfNight() {
        return this.turnOfDay() === this.turnsPerDay - 1;
    }

    inJail(hunter) {
        return this.plot !== null && this.plot.kind === 'corrupt-mayor' && this.plot.hunterKey === hunter.key;
    }

    isLured(hunter) {
        return this.plot !== null && this.plot.kind === 'false-trail' && this.plot.hunterKey === hunter.key;
    }

    livingHunters() {
        return this.hunters.filter(hunter => hunter.isAlive());
    }

    servantCount() {
        return this.zombieCount + Object.keys(this.guards).length;
    }

    plotPoints() {
        return Object.keys(this.turnedCities).length - this.plotPointsSpent;
    }

    hunterAt(hunter) {
        return this.hunterCities[hunter.key];
    }

    activeHunters() {
        return this.livingHunters().filter(hunter => !this.inJail(hunter));
    }

    huntersIn(cityKey) {
        return this.activeHunters().filter(hunter => this.hunterAt(hunter) === cityKey);
    }

    movers() {
        if (this.phase === 'moving') {
            return this.activeHunters().filter(hunter => !this.foughtThisTurn.has(hunter.key));
        }
        if (this.phase === 'fleeing') {
            return this.hunters.filter(hunter => this.fleeingKeys.has(hunter.key));
        }
        return [];
    }

    destinationsFor(hunter) {
        const city = this.hunterAt(hunter);
        if (this.phase === 'fleeing') {
            return this.cityMap.roadNeighbours[city];
        }
        const reachable = this.cityMap.hunterMoves(city, this.isNight());
        return this.isLured(hunter) ? this.closestTo(this.plot.city, reachable) : reachable;
    }

    closestTo(target, cityKeys) {
        const distances = this.cityMap.roadDistances(target);
        const shortest = Math.min(...cityKeys.map(key => distances[key]));
        return cityKeys.filter(key => distances[key] === shortest);
    }

    defaultDestination(hunter) {
        return this.isLured(hunter) ? this.destinationsFor(hunter)[0] : this.hunterAt(hunter);
    }

    nextTurn() {
        this.turn += 1;
        this.foughtThisTurn.clear();
        this.releasePrisoner();
        this.startPlot(this.guide.choosePlot());
        if (this.isNight()) {
            this.playVampireNight();
        } else {
            this.phase = 'moving';
        }
        this.visits[this.vampireCity] = this.turn;
    }

    findHunter(key) {
        return this.hunters.find(hunter => hunter.key === key);
    }

    releasePrisoner() {
        if (this.plot && this.plot.kind === 'corrupt-mayor' && this.plot.releaseTurn === this.turn) {
            this.record(`${this.findHunter(this.plot.hunterKey).name} is released from jail in ${this.cityName(this.plot.city)}.`);
            this.plot = null;
        }
    }

    canPlot(kind, hunter) {
        return this.plot === null && this.turn >= this.nextPlotTurn && this.plotPoints() >= this.plotCosts[kind]
            && hunter.isAlive() && hunter.key !== this.lastPlotVictim
            && (kind !== 'corrupt-mayor' || this.hunterAt(hunter) in this.visits);
    }

    lureCities(hunter) {
        const distances = this.cityMap.roadDistances(this.hunterAt(hunter));
        return Object.keys(distances).filter(key => distances[key] >= this.lureRange.nearest && distances[key] <= this.lureRange.farthest);
    }

    startPlot(choice) {
        if (!choice) {
            return;
        }
        const hunter = this.findHunter(choice.hunterKey);
        if (!this.canPlot(choice.kind, hunter) || (choice.kind === 'false-trail' && !this.lureCities(hunter).includes(choice.city))) {
            throw new Error(`The vampire cannot use ${choice.kind} against ${hunter.name}`);
        }
        this.plotPointsSpent += this.plotCosts[choice.kind];
        this.nextPlotTurn = this.turn + this.turnsBetweenPlots;
        this.lastPlotVictim = hunter.key;
        if (choice.kind === 'false-trail') {
            this.plot = { kind: choice.kind, hunterKey: hunter.key, city: choice.city };
            this.record(`A false trail! ${hunter.name} must hurry to ${this.cityName(choice.city)}.`, 'danger');
        } else {
            this.plot = { kind: choice.kind, hunterKey: hunter.key, city: this.hunterAt(hunter), releaseTurn: this.turn + this.arrestTurns };
            this.record(`The mayor of ${this.cityName(this.plot.city)} serves the vampire! ${hunter.name} is in jail for ${this.arrestTurns} turns. Another hunter can free them by arriving there.`, 'danger');
        }
    }

    endLure(hunter) {
        if (this.isLured(hunter)) {
            this.plot = null;
            this.record(`${hunter.name} is free from the false trail.`);
        }
    }

    vampireMoves() {
        const isFirstTurnOfNight = this.turnOfDay() === this.dayTurns;
        return this.cityMap.citiesWithin(this.vampireCity, isFirstTurnOfNight ? 2 : 1);
    }

    vampireCanFeed() {
        return this.isNight() && !this.fedTonight && !(this.vampireCity in this.turnedCities) && this.huntersIn(this.vampireCity).length === 0;
    }

    playVampireNight() {
        this.phase = 'moving';
        const action = this.guide.chooseNightAction();
        if (action.feeds) {
            this.feed();
            return;
        }
        if (!this.vampireMoves().includes(action.city)) {
            throw new Error(`The vampire cannot reach ${action.city}`);
        }
        const hasMoved = action.city !== this.vampireCity;
        if (hasMoved && action.leavesGuard) {
            this.leaveGuard();
        }
        this.vampireCity = action.city;
        this.takeGuardBack();
        if (hasMoved && this.huntersIn(action.city).length > 0) {
            this.startEncounter(true);
        }
    }

    canLeaveGuard() {
        return this.zombieCount > 0 && !(this.vampireCity in this.guards) && this.huntersIn(this.vampireCity).length === 0;
    }

    leaveGuard() {
        if (!this.canLeaveGuard()) {
            throw new Error(`The vampire cannot leave a guard in ${this.vampireCity}`);
        }
        this.zombieCount -= 1;
        this.guards[this.vampireCity] = this.guardMaxHp;
    }

    takeGuardBack() {
        if (this.vampireCity in this.guards) {
            delete this.guards[this.vampireCity];
            this.zombieCount += 1;
        }
    }

    feed() {
        if (!this.vampireCanFeed()) {
            throw new Error(`The vampire cannot feed in ${this.vampireCity}`);
        }
        this.fedTonight = true;
        this.turnedCities[this.vampireCity] = this.turn;
        if (Object.keys(this.turnedCities).length >= this.citiesToTurn) {
            this.finish('cities-turned');
        }
    }

    submitMoves(destinations) {
        this.requirePhase('moving');
        const movers = this.movers();
        this.moveHunters(movers, destinations);
        this.resolveMeetings();
    }

    resolveMeetings() {
        const newcomers = this.activeHunters().filter(hunter => !this.foughtThisTurn.has(hunter.key));
        newcomers.map(hunter => this.hunterAt(hunter)).filter(city => !(city in this.guards)).forEach(city => this.knownGuards.delete(city));
        const guarded = newcomers.map(hunter => this.hunterAt(hunter)).find(city => city in this.guards);
        if (guarded) {
            this.startGuardEncounter(guarded);
        } else if (this.huntersIn(this.vampireCity).length > 0) {
            this.startEncounter(false);
        } else {
            this.finishTurn();
        }
    }

    startGuardEncounter(city) {
        this.phase = 'fighting';
        this.knownGuards.add(city);
        const hunters = this.huntersIn(city).filter(hunter => !this.foughtThisTurn.has(hunter.key));
        this.encounter = { kind: 'guard', city: city, hunters: hunters, isAmbush: false };
        hunters.forEach(hunter => this.endLure(hunter));
        this.record(`A zombie guards ${this.cityName(city)}! ${hunters.map(hunter => hunter.name).join(' and ')} must fight it.`, 'danger');
    }

    moveHunters(movers, destinations) {
        const chosen = movers.map(hunter => destinations[hunter.key] || this.defaultDestination(hunter));
        movers.forEach((hunter, index) => {
            if (!this.destinationsFor(hunter).includes(chosen[index])) {
                throw new Error(`${hunter.name} cannot reach ${chosen[index]}`);
            }
        });
        movers.forEach((hunter, index) => {
            const hasMoved = this.hunterAt(hunter) !== chosen[index];
            this.hunterCities[hunter.key] = chosen[index];
            if (hasMoved) {
                this.freePrisonerIn(chosen[index], hunter);
            }
            if (this.isLured(hunter) && this.plot.city === chosen[index]) {
                this.endLure(hunter);
            }
        });
        movers.forEach(hunter => this.lookForTrail(hunter));
    }

    freePrisonerIn(city, rescuer) {
        if (this.plot && this.plot.kind === 'corrupt-mayor' && this.plot.city === city) {
            this.record(`${rescuer.name} frees ${this.findHunter(this.plot.hunterKey).name} from jail in ${this.cityName(city)}.`, 'clue');
            this.foughtThisTurn.add(this.plot.hunterKey);
            this.plot = null;
        }
    }

    lookForTrail(hunter) {
        const city = this.hunterAt(hunter);
        const lastVisit = this.visits[city];
        const isFresh = lastVisit !== undefined && this.turn - lastVisit <= this.trailMemory;
        if (city === this.vampireCity || !isFresh || this.sightings[city] === lastVisit) {
            return;
        }
        this.sightings[city] = lastVisit;
        const age = this.turn - lastVisit;
        const when = age === 0 ? 'this very turn' : `${age} ${age === 1 ? 'turn' : 'turns'} ago`;
        this.record(`${hunter.name} finds a trail in ${this.cityName(city)}: the vampire was here ${when}.`, 'clue');
    }

    startEncounter(isAmbush) {
        this.phase = 'fighting';
        this.encounter = { kind: 'vampire', city: this.vampireCity, hunters: this.huntersIn(this.vampireCity), isAmbush: isAmbush };
        this.encounter.hunters.forEach(hunter => this.endLure(hunter));
        this.sightings[this.vampireCity] = this.turn;
        const names = this.encounter.hunters.map(hunter => hunter.name).join(' and ');
        const city = this.cityName(this.vampireCity);
        this.record(isAmbush ? `The vampire attacks ${names} in ${city}!` : `${names} found the vampire in ${city}!`, 'danger');
    }

    finishFight(fight) {
        this.requirePhase('fighting');
        if (this.encounter.kind === 'guard') {
            this.settleGuard(fight);
        } else {
            this.zombieCount = fight.zombies.length;
            this.foughtToday.add(this.vampire.key);
        }
        for (const hunter of this.encounter.hunters) {
            this.foughtThisTurn.add(hunter.key);
            this.foughtToday.add(hunter.key);
        }
        if (!this.vampire.isAlive()) {
            this.finish('vampire-killed');
            return;
        }
        for (const hunter of this.encounter.hunters.filter(candidate => !candidate.isAlive())) {
            this.record(`${hunter.name} is dead.`, 'danger');
        }
        if (this.livingHunters().length === 0) {
            this.finish('hunters-dead');
            return;
        }
        const standing = fight.activeHunters();
        const fled = this.encounter.hunters.filter(hunter => hunter.isAlive() && !standing.includes(hunter));
        this.fleeingKeys = new Set(fled.map(hunter => hunter.key));
        if (fled.length > 0) {
            this.phase = 'fleeing';
        } else {
            this.settleFight();
        }
    }

    settleGuard(fight) {
        const city = this.encounter.city;
        if (fight.vampire.isAlive()) {
            this.guards[city] = fight.vampire.hp;
            this.record(`The zombie still guards ${this.cityName(city)}.`);
        } else {
            delete this.guards[city];
            this.knownGuards.delete(city);
            this.record(`The zombie in ${this.cityName(city)} is destroyed.`, 'clue');
        }
    }

    submitFlight(destinations) {
        this.requirePhase('fleeing');
        this.moveHunters(this.movers(), destinations);
        this.settleFight();
    }

    settleFight() {
        const { kind, isAmbush } = this.encounter;
        this.fleeingKeys.clear();
        this.encounter = null;
        if (kind === 'guard') {
            this.resolveMeetings();
            return;
        }
        this.vampireCity = this.guide.chooseRetreat();
        this.takeGuardBack();
        this.visits[this.vampireCity] = this.turn;
        this.record('The vampire slips away to a city 1 or 2 roads from there.');
        if (isAmbush) {
            this.phase = 'moving';
        } else {
            this.finishTurn();
        }
    }

    finishTurn() {
        if (this.turn === this.lastTurn) {
            this.finish('time-up');
            return;
        }
        if (this.turn % this.zombieInterval === 0 && this.servantCount() < this.maxZombies) {
            this.zombieCount += 1;
            this.record(`A zombie rises to serve the vampire. He now has ${this.servantCount()}.`, 'danger');
        }
        if (this.isLastTurnOfNight()) {
            this.breakDawn();
        }
        this.nextTurn();
    }

    breakDawn() {
        this.reportVictim();
        this.spreadRumour();
        this.livingHunters().forEach(hunter => this.regenerate(hunter));
        this.regenerate(this.vampire);
        this.foughtToday.clear();
        this.fedTonight = false;
    }

    reportVictim() {
        for (const [city, turn] of Object.entries(this.turnedCities)) {
            if (!(city in this.knownVictims)) {
                this.knownVictims[city] = turn;
                this.sightings[city] = Math.max(turn, this.sightings[city] || 0);
                const nightTurn = (turn - 1) % this.turnsPerDay - this.dayTurns;
                const when = ['1st', '2nd', '3rd'][nightTurn];
                this.record(`Dawn. A victim is found in ${this.cityName(city)}. The vampire fed there on the ${when} turn of the night.`, 'danger');
            }
        }
    }

    spreadRumour() {
        this.rumour = null;
        if (this.dayNumber() % this.dawnsBetweenRumours === 0) {
            this.rumour = this.cityMap.find(this.vampireCity).region;
            this.record(`Dawn. Rumours say the vampire is in ${this.cityMap.regionName(this.vampireCity)}.`, 'clue');
        }
    }

    regenerate(combatant) {
        if (this.foughtToday.has(combatant.key)) {
            return;
        }
        if (combatant.infected) {
            combatant.infected = false;
            return;
        }
        combatant.changeHp(Math.floor(combatant.maxHp * this.regenerationShare));
    }

    requirePhase(phase) {
        if (this.phase !== phase) {
            throw new Error(`This is the ${this.phase} phase, not ${phase}`);
        }
    }

    huntersWon() {
        return this.result === 'vampire-killed';
    }

    finish(result) {
        const endings = {
            'vampire-killed': 'The vampire is dead. The hunters win!',
            'cities-turned': `The vampire has turned ${this.citiesToTurn} cities. He wins!`,
            'hunters-dead': 'All three hunters are dead. The vampire wins!',
            'time-up': 'The vampire survived all 10 days. He wins!'
        };
        this.phase = 'over';
        this.result = result;
        this.encounter = null;
        Object.assign(this.knownVictims, this.turnedCities);
        this.record(endings[result], this.huntersWon() ? 'clue' : 'danger');
    }
}
