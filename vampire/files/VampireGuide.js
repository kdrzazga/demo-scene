class VampireGuide {
    constructor(hunt) {
        this.hunt = hunt;
        this.boldness = 0.8;
        this.lateFeedingChance = 0.2;
        this.safeFeedingDistance = 2;
        this.comfortableDistance = 4;
        this.restlessness = 1.5;
        this.hunger = 0.8;
        this.ambushAppeal = 3;
        this.ambushMinimumHp = 20;
        this.daylightDread = 1.5;
        this.crowdFear = 10;
        this.plotThreshold = 2;
        this.threatDistance = 4;
        this.companyThreat = 1.5;
        this.guardChance = 0.6;
    }

    chooseLair() {
        const lairs = this.hunt.lairs();
        return lairs[Math.floor(this.hunt.random() * lairs.length)];
    }

    chooseNightAction() {
        if (this.wantsToFeed()) {
            return { feeds: true };
        }
        return { feeds: false, city: this.pickBest(this.hunt.vampireMoves()), leavesGuard: this.wantsToLeaveGuard() };
    }

    wantsToLeaveGuard() {
        return this.hunt.canLeaveGuard() && this.hunt.vampireCity in this.hunt.turnedCities && this.hunt.random() < this.guardChance;
    }

    choosePlot() {
        const victims = this.hunt.livingHunters().filter(hunter => ['false-trail', 'corrupt-mayor'].some(kind => this.hunt.canPlot(kind, hunter)));
        if (victims.length === 0) {
            return this.chooseTheft();
        }
        const ranked = victims.map(hunter => ({ hunter: hunter, threat: this.threatOf(hunter) }));
        const { hunter, threat } = ranked.reduce((worst, candidate) => candidate.threat > worst.threat ? candidate : worst);
        if (threat < this.plotThreshold) {
            return this.chooseTheft();
        }
        if (this.hunt.canPlot('corrupt-mayor', hunter)) {
            return { kind: 'corrupt-mayor', hunterKey: hunter.key };
        }
        const distances = this.hunt.cityMap.roadDistances(this.hunt.vampireCity);
        const lures = this.hunt.lureCities(hunter);
        return { kind: 'false-trail', hunterKey: hunter.key, city: lures[this.indexOfFarthest(lures, distances)] };
    }

    chooseTheft() {
        const marks = this.hunt.livingHunters().filter(hunter => this.hunt.canPlot('thief', hunter));
        if (marks.length === 0) {
            return null;
        }
        const richest = marks.reduce((best, hunter) => this.hunt.valuablesOf(hunter).length > this.hunt.valuablesOf(best).length ? hunter : best);
        return { kind: 'thief', hunterKey: richest.key };
    }

    threatOf(hunter) {
        const distances = this.hunt.cityMap.roadDistances(this.hunt.hunterAt(hunter));
        const company = this.hunt.visibleHunters().filter(other => other !== hunter && distances[this.hunt.hunterAt(other)] <= 1).length;
        return Math.max(0, this.threatDistance - distances[this.hunt.vampireCity]) + this.companyThreat * company;
    }

    indexOfFarthest(cities, distances) {
        return cities.reduce((best, city, index) => distances[city] > distances[cities[best]] ? index : best, 0);
    }

    wantsToFeed() {
        if (!this.hunt.vampireCanFeed()) {
            return false;
        }
        if (Object.keys(this.hunt.turnedCities).length === this.hunt.citiesToTurn - 1) {
            return true;
        }
        const chance = this.hunt.isLastTurnOfNight() ? this.lateFeedingChance : this.boldness;
        return this.roadsToHunters(this.hunt.vampireCity) >= this.safeFeedingDistance && this.hunt.random() < chance;
    }

    chooseRetreat() {
        return this.pickBest(this.hunt.retreatOptions());
    }

    pickBest(cities) {
        const ranked = cities.map(city => ({ city: city, appeal: this.appealOf(city) }));
        return ranked.reduce((best, candidate) => candidate.appeal > best.appeal ? candidate : best).city;
    }

    appealOf(city) {
        const mood = this.hunt.random() * this.restlessness;
        const hunters = this.hunt.huntersIn(city);
        if (hunters.length > 0) {
            const canAmbush = hunters.length === 1 && this.hunt.vampire.hp >= this.ambushMinimumHp;
            return mood + (canAmbush ? this.ambushAppeal : -this.crowdFear);
        }
        const distance = Math.min(this.roadsToHunters(city), this.comfortableDistance);
        const meal = city in this.hunt.turnedCities ? 0 : this.hunger;
        const danger = this.hunt.isLastTurnOfNight() && this.isReachableByDay(city) ? this.daylightDread : 0;
        return mood + distance + meal - danger;
    }

    roadsToHunters(city) {
        return this.hunt.cityMap.distanceToNearest(city, this.hunt.visibleHunters().map(hunter => this.hunt.hunterAt(hunter)));
    }

    isReachableByDay(city) {
        return this.hunt.visibleHunters().some(hunter => this.hunt.cityMap.hunterMoves(this.hunt.hunterAt(hunter), false).includes(city));
    }
}
