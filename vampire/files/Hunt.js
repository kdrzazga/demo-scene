class Hunt {
    constructor(cityMap, hunters, vampire, random, humanSide = 'hunters', ruleset = new Ruleset('new')) {
        this.ruleset = ruleset;
        this.cityMap = cityMap;
        this.hunters = hunters;
        this.vampire = vampire;
        this.random = random;
        this.humanSide = humanSide;
        this.turnsPerDay = 6;
        this.dayTurns = 3;
        this.lastTurn = 60;
        this.citiesToTurn = 6;
        this.trailMemory = 6;
        this.zombieInterval = 5;
        this.maxZombies = 3;
        this.scareFightsLeft = ruleset.scareFights;
        this.vampireDaySight = ruleset.vampireDaySight;
        this.vampireNightSight = ruleset.vampireNightSight;
        this.guardSightByDay = ruleset.guardSightByDay;
        this.regenerationShare = 0.1;
        this.healingEveryDays = 3;
        this.extraBleedingTurns = ruleset.extraBleedingTurns;
        this.healingPerTime = 1;
        this.healingAfterFight = 3;
        this.dawnsBetweenRumours = 1;
        this.sightingTurnsOfDay = humanSide === 'hunters' ? ruleset.sightingTurnsOfDay : [];
        this.garlicDelay = ruleset.garlicDelay;
        this.garlicTurns = ruleset.garlicTurns;
        this.garlicNeighbours = cityMap.garlicNeighbours ?? ruleset.garlicNeighbours;
        this.victimsWithoutGarlic = cityMap.victimsWithoutGarlic;
        this.plotCosts = { 'false-trail': 1, 'corrupt-mayor': 2, 'thief': 0 };
        this.thiefTurns = ruleset.thiefTurns;
        this.valuableChips = ['silver-bullet', 'crucifix', 'holy-water', 'peg'];
        this.chipCatalog = new ChipCatalog(ruleset);
        this.arrestTurns = 4;
        this.turnsBetweenPlots = 12;
        this.lureRange = cityMap.lureRange;
        this.guardMaxHp = 2;
        this.startDistance = cityMap.startDistance;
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
        this.heading = null;
        this.garlic = {};
        this.plot = null;
        this.feast = null;
        this.plotPointsSpent = 0;
        this.nextPlotTurn = 0;
        this.lastPlotVictim = null;
        this.thievesHired = 0;
        this.guards = {};
        this.knownGuards = new Set();
        this.foughtThisTurn = new Set();
        this.foughtToday = new Set();
        this.fleeingKeys = new Set();
        this.fedTonight = false;
        this.hunterCities = { ...cityMap.startCities };
        this.startCities = Object.values(this.hunterCities);
        this.vampireCity = null;
        this.cityAtTurnStart = null;
        this.visits = {};
        this.chronicle = {};
        this.lastEncounter = null;
        this.retreatsAfterAmbush = false;
        this.guide = new VampireGuide(this);
        this.hunterGuide = new HunterGuide(this);
        if (this.vampireIsHuman()) {
            this.phase = 'lair';
        } else {
            this.settleInLair(this.guide.chooseLair());
        }
    }

    vampireIsHuman() {
        return this.humanSide === 'vampire';
    }

    lairs() {
        return this.cityMap.cities.map(city => city.key)
            .filter(key => this.cityMap.distanceToNearest(key, this.startCities) >= this.startDistance);
    }

    submitLair(city) {
        this.requirePhase('lair');
        if (!this.lairs().includes(city)) {
            throw new Error(`${city} is too close to the hunters`);
        }
        this.settleInLair(city);
    }

    settleInLair(city) {
        this.vampireCity = city;
        this.visits = { [city]: 0 };
        this.record('The hunt begins. The vampire is hiding in one of the cities.');
        this.nextTurn();
    }

    visibleVictims() {
        return this.vampireIsHuman() ? this.turnedCities : this.knownVictims;
    }

    visibleGuards() {
        return this.vampireIsHuman() ? Object.keys(this.guards) : [...this.knownGuards];
    }

    record(text, kind = 'news', isForHuntersOnly = false) {
        this.journal.push({ turn: this.turn, text: text, kind: kind, isForHuntersOnly: isForHuntersOnly });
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

    isFeasting(hunter) {
        return this.feast !== null && this.feast.hunterKey === hunter.key;
    }

    isLured(hunter) {
        return this.plot !== null && this.plot.kind === 'false-trail' && this.plot.hunterKey === hunter.key;
    }

    seesHunter(hunter) {
        return this.vampireCity === null || this.cityMap.roadDistances(this.vampireCity)[this.hunterAt(hunter)] <= this.vampireSightRange();
    }

    vampireSightRange() {
        return this.isNight() ? this.vampireNightSight : this.vampireDaySight;
    }

    citiesSeenByHunters(range) {
        const seen = new Map();
        for (const hunter of this.activeHunters()) {
            for (const city of this.cityMap.citiesWithin(this.hunterAt(hunter), range)) {
                seen.set(city, [...(seen.get(city) || []), hunter]);
            }
        }
        return seen;
    }

    spotGuards() {
        if (this.isNight() || this.guardSightByDay === null) {
            return;
        }
        for (const [city, watchers] of this.citiesSeenByHunters(this.guardSightByDay)) {
            if (!(city in this.guards)) {
                this.knownGuards.delete(city);
            } else if (!this.knownGuards.has(city)) {
                this.knownGuards.add(city);
                const names = watchers.map(hunter => hunter.name).join(' and ');
                this.record(`${names} ${watchers.length === 1 ? 'sees' : 'see'} a zombie guarding ${this.cityName(city)}.`, 'clue');
            }
        }
    }

    visibleHunters() {
        return this.activeHunters().filter(hunter => this.seesHunter(hunter));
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
        return this.livingHunters().filter(hunter => !this.inJail(hunter) && !this.isFeasting(hunter));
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
        const reachable = this.cityMap.hunterMoves(city, this.isNight(), hunter.traits.nightRoads);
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
        this.cityAtTurnStart = this.vampireCity;
        this.foughtThisTurn.clear();
        this.renewGarlic();
        this.releasePrisoner();
        this.bleedHunters();
        if (this.phase === 'over') {
            return;
        }
        this.endFeast();
        this.inviteToFeast();
        if (this.vampireIsHuman()) {
            this.phase = 'vampire';
            return;
        }
        this.startPlot(this.guide.choosePlot());
        this.playVampireTurn(this.isNight() ? this.guide.chooseNightAction() : null);
    }

    submitVampireTurn(action) {
        this.requirePhase('vampire');
        this.playVampireTurn(this.isNight() ? action : null);
    }

    playVampireTurn(action) {
        this.phase = 'moving';
        if (action) {
            this.playVampireNight(action);
        }
        this.visits[this.vampireCity] = this.turn;
        this.spotGuards();
        this.letHuntersAct();
    }

    letHuntersAct() {
        if (!this.vampireIsHuman()) {
            return;
        }
        if (this.phase === 'moving') {
            this.submitMoves(this.hunterGuide.chooseMoves());
        } else if (this.phase === 'fleeing') {
            this.submitFlight(this.hunterGuide.chooseFlight());
        }
    }

    bleedHunters() {
        for (const hunter of this.livingHunters().filter(candidate => candidate.bleedingPerTurn() > 0)) {
            const loss = hunter.bleed();
            if (hunter.isAlive()) {
                this.record(`${hunter.name} bleeds from the bites and loses ${loss} HP.`, 'danger');
            } else {
                this.record(`${hunter.name} bleeds to death.`, 'danger');
                this.forgetPlotAgainst(hunter);
            }
        }
        if (this.livingHunters().length === 0) {
            this.finish('hunters-dead');
        }
    }

    forgetPlotAgainst(hunter) {
        if (this.plot && this.plot.hunterKey === hunter.key) {
            this.plot = null;
        }
    }

    woundBitten(fight) {
        if (!this.ruleset.bitesBleed) {
            return;
        }
        for (const [key, bites] of Object.entries(fight.bites)) {
            const hunter = this.findHunter(key);
            if (hunter.isAlive()) {
                const turns = bites + (this.extraBleedingTurns[key] ?? 0);
                hunter.addWound(turns);
                this.record(`${hunter.name} was bitten ${bites === 1 ? 'once' : `${bites} times`}. He will lose 1 more HP each turn for ${turns === 1 ? 'the next turn' : `the next ${turns} turns`}.`, 'danger');
            }
        }
    }

    findHunter(key) {
        return this.hunters.find(hunter => hunter.key === key);
    }

    endFeast() {
        if (this.feast && this.turn >= this.feast.endTurn) {
            const guest = this.findHunter(this.feast.hunterKey);
            this.feast = null;
            if (guest.isAlive()) {
                this.record(`${guest.name} is back from the feast.`);
            }
        }
    }

    inviteToFeast() {
        if (this.turnOfDay() !== this.dayTurns + 1) {
            return;
        }
        const guest = this.activeHunters().filter(hunter => hunter.traits.feastChance).find(hunter => this.random() < hunter.traits.feastChance);
        if (guest) {
            this.feast = { hunterKey: guest.key, city: this.hunterAt(guest), endTurn: this.turn + this.turnsPerDay - this.turnOfDay() };
            this.record(`${guest.name} joined a feast in ${this.cityName(this.feast.city)}, and currently cannot take part in the hunt.`, 'danger');
        }
    }

    releasePrisoner() {
        if (this.plot && this.plot.kind === 'corrupt-mayor' && this.plot.releaseTurn === this.turn) {
            this.record(`${this.findHunter(this.plot.hunterKey).name} is released from jail in ${this.cityName(this.plot.city)}.`);
            this.plot = null;
        }
    }

    canPlot(kind, hunter) {
        return this.plot === null && this.turn >= this.nextPlotTurn && this.seesHunter(hunter) && this.plotPoints() >= this.plotCosts[kind]
            && hunter.isAlive() && !this.isFeasting(hunter) && hunter.key !== this.lastPlotVictim
            && (kind !== 'false-trail' || (!hunter.traits.ignoresFalseTrails && this.lureCities(hunter).length > 0))
            && (kind !== 'corrupt-mayor' || this.hunterAt(hunter) in this.visits)
            && (kind !== 'thief' || (this.thiefIsAvailable() && this.valuablesOf(hunter).length > 0));
    }

    thiefIsAvailable() {
        return this.thievesHired < this.thiefTurns.length && this.turn >= this.thiefTurns[this.thievesHired];
    }

    thievesLeft() {
        return this.thiefTurns.length - this.thievesHired;
    }

    valuablesOf(hunter) {
        return this.chipCatalog.chipsFor(hunter).filter(chip => this.valuableChips.includes(chip.key));
    }

    hireThief(hunter) {
        const valuables = this.valuablesOf(hunter);
        const stolen = valuables[Math.floor(this.random() * valuables.length)];
        hunter.loseChip(stolen.key);
        this.thievesHired += 1;
        this.record(`A thief hired by the vampire robs ${hunter.name} in ${this.cityName(this.hunterAt(hunter))}! The ${stolen.name.toLowerCase()} is gone for good.`, 'danger');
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
        if (choice.kind === 'thief') {
            this.hireThief(hunter);
        } else if (choice.kind === 'false-trail') {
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
        return this.openCities(this.cityMap.citiesWithin(this.vampireCity, isFirstTurnOfNight ? 2 : 1), this.vampireCity, this.turn);
    }

    openCities(cityKeys, currentCity, turn) {
        return cityKeys.filter(key => key === currentCity || !this.hasGarlic(key, turn));
    }

    hasGarlic(city, turn = this.turn) {
        return city in this.garlic && turn >= this.garlic[city].start && turn < this.garlic[city].end;
    }

    garlicCities() {
        return Object.keys(this.garlic).filter(city => this.hasGarlic(city));
    }

    renewGarlic() {
        if (this.garlicTurns === 0) {
            return;
        }
        const withered = Object.keys(this.garlic).filter(city => this.garlic[city].end === this.turn);
        if (withered.length > 0) {
            this.record(`The garlic has withered in ${this.nameCities(withered)}.`);
        }
        this.citiesAfraidOfVampire()
            .filter(city => this.turnedCities[city] + this.garlicDelay === this.turn)
            .forEach(city => this.hangGarlicAround(city));
    }

    citiesAfraidOfVampire() {
        return Object.keys(this.turnedCities)
            .sort((first, second) => this.turnedCities[first] - this.turnedCities[second])
            .slice(this.victimsWithoutGarlic);
    }

    hangGarlicAround(city) {
        const neighbours = this.shuffle(this.cityMap.roadNeighbours[city].filter(key => !this.hasGarlic(key)));
        const candidates = this.garlicNeighbours > 0 ? [city, ...neighbours] : [city];
        const protectedCities = [];
        for (const candidate of candidates) {
            if (protectedCities.length <= this.garlicNeighbours && this.leavesWaysOut(candidate)) {
                this.hangGarlic(candidate);
                protectedCities.push(candidate);
            }
        }
        if (protectedCities.length > 0) {
            this.record(`Garlic hangs on every door in ${this.nameCities(protectedCities)}. The vampire cannot enter for ${this.garlicTurns} turns.`, 'clue');
        }
    }

    hangGarlic(city) {
        const start = this.hasGarlic(city) ? this.garlic[city].start : this.turn;
        this.garlic[city] = { start: start, end: this.turn + this.garlicTurns };
    }

    leavesWaysOut(candidate) {
        return this.cityMap.roadNeighbours[candidate].every(city =>
            this.cityMap.roadNeighbours[city].some(key => key !== candidate && !this.hasGarlic(key)));
    }

    shuffle(items) {
        return items.map(item => ({ item: item, order: this.random() }))
            .sort((first, second) => first.order - second.order)
            .map(entry => entry.item);
    }

    nameCities(cityKeys) {
        const names = cityKeys.map(key => this.cityName(key));
        return names.length === 1 ? names[0] : `${names.slice(0, -1).join(', ')} and ${names[names.length - 1]}`;
    }

    vampireCanFeed() {
        return this.isNight() && !this.fedTonight && !(this.vampireCity in this.turnedCities) && this.huntersIn(this.vampireCity).length === 0;
    }

    playVampireNight(action = this.guide.chooseNightAction()) {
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
        if (this.vampireIsHuman()) {
            this.finishFight(this.hunterGuide.fightGuard());
        }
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
        this.spotGuards();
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
        this.record(`${hunter.name} finds a trail in ${this.cityName(city)}: the vampire was here ${when}.`, 'clue', true);
    }

    startEncounter(isAmbush) {
        this.phase = 'fighting';
        this.encounter = { kind: 'vampire', city: this.vampireCity, hunters: this.huntersIn(this.vampireCity), isAmbush: isAmbush };
        this.encounter.hunters.forEach(hunter => this.endLure(hunter));
        this.sightings[this.vampireCity] = this.turn;
        this.lastEncounter = { city: this.vampireCity, turn: this.turn };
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
            this.vampire.allowHealing(this.healingAfterFight);
            this.foughtToday.add(this.vampire.key);
            this.spendScare(fight);
        }
        for (const hunter of this.encounter.hunters) {
            this.foughtThisTurn.add(hunter.key);
            hunter.allowHealing(this.healingAfterFight);
            this.foughtToday.add(hunter.key);
        }
        this.woundBitten(fight);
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
            this.letHuntersAct();
        } else {
            this.settleFight();
        }
    }

    spendScare(fight) {
        if (fight.scared.length === 0) {
            return;
        }
        this.scareFightsLeft -= 1;
        const names = fight.scared.map(key => this.findHunter(key).name).join(' and ');
        this.record(`The vampire scared ${names} out of the fight. He can scare in ${this.scareFightsLeft} more ${this.scareFightsLeft === 1 ? 'fight' : 'fights'}.`, 'danger');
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
        this.retreatsAfterAmbush = isAmbush;
        if (this.vampireIsHuman()) {
            this.phase = 'retreating';
        } else {
            this.retreatTo(this.guide.chooseRetreat());
        }
    }

    retreatOptions() {
        const free = this.cityMap.citiesWithin(this.vampireCity, 2).filter(city => city !== this.vampireCity && this.huntersIn(city).length === 0);
        const open = this.openCities(free, this.vampireCity, this.turn);
        return open.length > 0 ? open : free;
    }

    submitRetreat(city) {
        this.requirePhase('retreating');
        if (!this.retreatOptions().includes(city)) {
            throw new Error(`The vampire cannot retreat to ${city}`);
        }
        this.retreatTo(city);
    }

    retreatTo(city) {
        this.vampireCity = city;
        this.takeGuardBack();
        this.visits[this.vampireCity] = this.turn;
        this.record('The vampire slips away to a city 1 or 2 roads from there.');
        this.spotGuards();
        if (this.retreatsAfterAmbush) {
            this.phase = 'moving';
            this.letHuntersAct();
        } else {
            this.finishTurn();
        }
    }

    finishTurn() {
        this.chronicle[this.turn] = { hunterCities: this.activeHunters().map(hunter => this.hunterAt(hunter)), region: null };
        if (this.turn === this.lastTurn) {
            this.finish('time-up');
            return;
        }
        if (this.turn % this.zombieInterval === 0) {
            this.raiseZombie();
        }
        if (this.sightingTurnsOfDay.includes(this.turnOfDay())) {
            this.spreadSighting();
        }
        if (this.isLastTurnOfNight()) {
            this.breakDawn();
        }
        this.nextTurn();
    }

    raiseZombie() {
        const isHungry = this.ruleset.zombiesNeedFeeding && !this.fedSince(this.turn - this.zombieInterval);
        if (this.servantCount() >= this.maxZombies || isHungry) {
            return;
        }
        this.zombieCount += 1;
        this.record(`A zombie rises to serve the vampire. He now has ${this.servantCount()}.`, 'danger');
    }

    fedSince(turn) {
        return Object.values(this.turnedCities).some(fedTurn => fedTurn > turn);
    }

    breakDawn() {
        this.reportVictim();
        this.spreadRumour();
        if (!this.ruleset.slowHealing) {
            this.livingHunters().forEach(hunter => this.regenerate(hunter));
            this.regenerate(this.vampire);
        } else if (this.dayNumber() % this.healingEveryDays === 0) {
            this.healWounds();
        }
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

    spreadSighting() {
        const from = this.cityAtTurnStart;
        const to = this.vampireCity;
        this.heading = { from: from, to: to, turn: this.turn };
        this.sightings[from] = Math.max(this.turn - 1, this.sightings[from] || 0);
        this.sightings[to] = this.turn;
        const direction = from === to ? 'He is still there.' : `He is heading towards ${this.cityName(to)}.`;
        this.record(`Rumours: the vampire was seen in ${this.cityName(from)}. ${direction}`, 'clue');
    }

    spreadRumour() {
        if (this.sightingTurnsOfDay.length > 0) {
            return;
        }
        this.rumour = null;
        if (this.dayNumber() % this.dawnsBetweenRumours === 0) {
            this.rumour = this.cityMap.find(this.vampireCity).region;
            this.chronicle[this.turn].region = this.rumour;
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

    healWounds() {
        const patients = this.livingHunters().filter(hunter => !hunter.infected && hunter.healingRoom() > 0);
        this.livingHunters().forEach(hunter => { hunter.infected = false; });
        if (patients.length > 0) {
            const mostHurt = patients.reduce((worst, hunter) => hunter.maxHp - hunter.hp > worst.maxHp - worst.hp ? hunter : worst);
            mostHurt.heal(this.healingPerTime);
            this.record(`${mostHurt.name}, the most hurt, heals ${this.healingPerTime} HP.`);
        }
        this.vampire.heal(this.healingPerTime);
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
