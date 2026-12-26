class Basilisk extends Monster {
    constructor(basicHp = 10) {
        super('Basilisk', basicHp + 2);
        this.power = '2 S: the opponent has 1 re-toss fewer next turn. 4 S: 2 re-tosses fewer.';
    }

    gazeFor(specialCount) {
        return Math.min(2, Math.floor(specialCount / 2));
    }

    describeSpecial(specialCount) {
        const gaze = this.gazeFor(specialCount);
        return gaze > 0
            ? `${specialCount} S let ${this.name} petrify the opponent: ${gaze} re-toss${gaze === 1 ? '' : 'es'} fewer next turn`
            : `Nothing yet: ${this.name} needs 2 S to petrify the opponent`;
    }
}
