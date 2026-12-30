class HunterGuide {
    constructor(hunt) {
        this.hunt = hunt;
        this.cityMap = hunt.cityMap;
        this.fading = 0.5;
        this.guardFear = 0.1;
    }

    estimateOdds() {
        const sightings = Object.entries(this.hunt.sightings).sort((first, second) => second[1] - first[1]);
        let turn = 0;
        let odds = this.spreadEvenly(this.hunt.lairs());
        if (sightings.length > 0) {
            const [city, seenTurn] = sightings[0];
            turn = seenTurn;
            odds = this.oddsAfterSighting(city, seenTurn);
        }
        odds = this.applyKnowledge(odds, this.hunt.chronicle[turn]);
        for (let later = turn + 1; later <= this.hunt.turn; later += 1) {
            odds = this.applyKnowledge(this.letVampireMove(odds, later), this.hunt.chronicle[later]);
        }
        const huntersNow = this.hunt.activeHunters().map(hunter => this.hunt.hunterAt(hunter));
        return this.applyKnowledge(odds, { hunterCities: huntersNow, region: null });
    }

    oddsAfterSighting(city, turn) {
        const encounter = this.hunt.lastEncounter;
        if (encounter && encounter.city === city && encounter.turn === turn) {
            const nearby = this.cityMap.citiesWithin(city, 2).filter(key => key !== city);
            const open = this.hunt.openCities(nearby, city, turn);
            return this.spreadEvenly(open.length > 0 ? open : nearby);
        }
        return { [city]: 1 };
    }

    spreadEvenly(cityKeys) {
        return Object.fromEntries(cityKeys.map(key => [key, 1 / cityKeys.length]));
    }

    letVampireMove(odds, turn) {
        const nightTurn = (turn - 1) % this.hunt.turnsPerDay - this.hunt.dayTurns;
        if (nightTurn < 0) {
            return odds;
        }
        const moved = {};
        for (const [city, chance] of Object.entries(odds)) {
            const moves = this.hunt.openCities(this.cityMap.citiesWithin(city, nightTurn === 0 ? 2 : 1), city, turn);
            moves.forEach(key => { moved[key] = (moved[key] || 0) + chance / moves.length; });
        }
        return moved;
    }

    applyKnowledge(odds, knowledge) {
        if (!knowledge) {
            return odds;
        }
        const possible = Object.entries(odds).filter(([city]) => !knowledge.hunterCities.includes(city)
            && (!knowledge.region || this.cityMap.find(city).region === knowledge.region));
        const total = possible.reduce((sum, [, chance]) => sum + chance, 0);
        return total > 0 ? Object.fromEntries(possible.map(([city, chance]) => [city, chance / total])) : odds;
    }

    chooseMoves() {
        const free = this.hunt.movers().filter(hunter => !this.hunt.isLured(hunter));
        if (free.length === 0) {
            return {};
        }
        const leader = free.reduce((best, hunter) => hunter.maxHp > best.maxHp ? hunter : best);
        const moves = {};
        const rescuer = this.findRescuer(free, leader);
        if (rescuer) {
            moves[rescuer.key] = this.hunt.plot.city;
        }
        if (leader !== rescuer) {
            moves[leader.key] = this.bestHuntingCity(leader);
        }
        for (const hunter of free.filter(candidate => !(candidate.key in moves))) {
            moves[hunter.key] = this.closestCity(this.hunt.destinationsFor(hunter), moves[leader.key]);
        }
        return moves;
    }

    findRescuer(hunters, leader) {
        if (!this.hunt.plot || this.hunt.plot.kind !== 'corrupt-mayor') {
            return null;
        }
        const prison = this.hunt.plot.city;
        const able = hunters.filter(hunter => this.hunt.hunterAt(hunter) !== prison && this.hunt.destinationsFor(hunter).includes(prison));
        return able.find(hunter => hunter !== leader) || able[0] || null;
    }

    bestHuntingCity(hunter) {
        const odds = Object.entries(this.estimateOdds());
        const ranked = this.hunt.destinationsFor(hunter).map(city => ({ city: city, appeal: this.appealOf(city, odds) }));
        return ranked.reduce((best, candidate) => candidate.appeal > best.appeal ? candidate : best).city;
    }

    appealOf(city, odds) {
        const distances = this.hunt.isNight() ? this.cityMap.roadDistances(city) : this.cityMap.dayMoveDistances(city);
        const closeness = odds.reduce((sum, [target, chance]) => sum + chance * this.fading ** distances[target], 0);
        const directHit = odds.filter(([target]) => target === city).reduce((sum, [, chance]) => sum + chance, 0);
        return closeness + directHit - (this.hunt.knownGuards.has(city) ? this.guardFear : 0);
    }

    closestCity(cityKeys, goal) {
        const distances = this.cityMap.roadDistances(goal);
        return cityKeys.reduce((best, key) => distances[key] < distances[best] ? key : best);
    }

    chooseFlight() {
        return Object.fromEntries(this.hunt.movers().map(hunter => {
            const friends = this.hunt.livingHunters().filter(other => other !== hunter).map(other => this.hunt.hunterAt(other));
            const options = this.hunt.destinationsFor(hunter);
            const distanceToFriends = city => friends.length > 0 ? this.cityMap.distanceToNearest(city, friends) : 0;
            return [hunter.key, options.reduce((best, city) => distanceToFriends(city) < distanceToFriends(best) ? city : best)];
        }));
    }

    fightGuard() {
        const setup = new GuardSetup(this.hunt);
        const fight = setup.createFight(this.hunt.random);
        const plans = Object.fromEntries(fight.activeHunters().map(hunter => [hunter.key, Array(fight.actionsPerClash).fill('sword')]));
        fight.startClash(plans, setup.createMind(fight, this.hunt.random).planClash());
        while (fight.clashIsRunning()) {
            fight.playAction();
        }
        return fight;
    }
}
