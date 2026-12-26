class EncounterTable {
    constructor(dice) {
        this.dice = dice;
        this.bestiary = new Bestiary();
        this.middleFrom = 4;
        this.deepFrom = 7;
        this.metKeys = new Set();
        this.onlyOnce = ['banditLeader', 'youngTroll'];
        this.early = [
            { giantRat: 3, spider: 2 },
            { spider: 4, lizard: 2 },
            { centipede: 1, giantRat: 2 },
            { ratSwarm: 1, giantRat: 2 },
            { goblin: 2, shaman: 1 }
        ];
        this.middle = [
            { goblin: 4, giantRat: 2 },
            { goblin: 4, shaman: 1 },
            { kobold: 3, giantRat: 3 },
            { centipede: 2, giantRat: 3 },
            { bandit: 3, kobold: 2 }
        ];
        this.deep = [
            { goblin: 4, shaman: 2 },
            { goblin: 3, kobold: 3, shaman: 1 },
            { bandit: 4, shaman: 1 },
            { banditLeader: 1, bandit: 3, kobold: 2 },
            { giantLizard: 2, centipede: 2, lizard: 2 },
            { youngTroll: 1, goblin: 2, shaman: 1 }
        ];
    }

    rollMonsters(chamberNumber) {
        const group = this.dice.pick(this.groupsFor(chamberNumber));
        Object.keys(group).forEach(key => this.metKeys.add(key));
        return Object.entries(group).flatMap(([key, count]) => this.bestiary.createGroup(key, count));
    }

    groupsFor(chamberNumber) {
        if (chamberNumber < this.middleFrom) return this.early;
        if (chamberNumber < this.deepFrom) return this.middle;
        if (!this.metKeys.has('shaman')) return this.deep.filter(group => group.shaman);
        return this.deep.filter(group => !this.onlyOnce.some(key => group[key] && this.metKeys.has(key)));
    }
}
