class Ruleset {
    constructor(kind) {
        const isNew = kind === 'new';
        this.kind = isNew ? 'new' : 'classic';
        this.name = isNew ? 'New' : 'Classic';
        this.hunterHp = isNew ? { 'van-helsing': 10, 'zdenek': 24, 'holmwood': 20, 'zagloba': 40, 'assassin': 20 }
            : { 'van-helsing': 10, 'zdenek': 16, 'holmwood': 12, 'zagloba': 24, 'assassin': 12 };
        this.vampireHp = isNew ? 58 : 45;
        this.fixedVampireLoss = isNew ? { 'crucifix': 6, 'holy-water': 5, 'peg': 7 } : {};
        this.vampireLossMultipliers = isNew ? { 'silver-bullet': 3 } : {};
        this.hasScare = isNew;
        this.scareFights = isNew ? 3 : 0;
        this.bitesBleed = isNew;
        this.extraBleedingTurns = isNew ? { 'van-helsing': 1 } : {};
        this.vampireDaySight = isNew ? 1 : Infinity;
        this.vampireNightSight = isNew ? 3 : Infinity;
        this.guardSightByDay = isNew ? 1 : null;
        this.zombiesNeedFeeding = isNew;
        this.slowHealing = isNew;
        this.sightingTurnsOfDay = isNew ? [3, 4] : [];
        this.garlicDelay = 12;
        this.garlicTurns = isNew ? 20 : 0;
        this.garlicNeighbours = 2;
        this.thiefTurns = isNew ? [30, 55] : [];
    }
}
