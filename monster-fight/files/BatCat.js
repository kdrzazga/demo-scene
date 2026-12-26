class BatCat extends Monster {
    constructor(basicHp = 10) {
        super('Bat Cat', basicHp - 1);
        this.power = 'Every 2 S: the opponent loses 1 HP and Bat Cat heals 1 HP.';
    }

    drainFor(specialCount) {
        return Math.floor(specialCount / 2);
    }

    describeSpecial(specialCount) {
        const drain = this.drainFor(specialCount);
        return drain > 0
            ? `${specialCount} S let ${this.name} drink ${drain} HP from the opponent`
            : `Nothing yet: ${this.name} needs 2 S to drink blood`;
    }
}
