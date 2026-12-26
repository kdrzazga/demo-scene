class Amulet {
    constructor() {
        this.charges = 3;
        this.reboundRoll = 6;
    }

    canRepel() {
        return this.charges > 0;
    }

    repel(dice) {
        this.charges--;
        return { chargesLeft: this.charges, isRebound: dice.roll(this.reboundRoll) === this.reboundRoll };
    }

    describe() {
        return this.charges === 1 ? '1 charge' : `${this.charges} charges`;
    }
}
