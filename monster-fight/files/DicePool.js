class DicePool {
    constructor(dice, redCount, whiteCount) {
        this.dice = dice;
        this.all = [
            ...Array.from({ length: redCount }, () => ({ colour: 'red', face: null })),
            ...Array.from({ length: whiteCount }, () => ({ colour: 'white', face: null }))
        ];
        this.retoss([]);
    }

    retoss(keptIndexes) {
        this.all.forEach((die, index) => {
            if (!keptIndexes.includes(index)) {
                die.face = this.dice.toss();
            }
        });
    }

    faces() {
        return this.all.map(die => die.face);
    }

    count(face) {
        return this.all.filter(die => die.face === face).length;
    }
}
