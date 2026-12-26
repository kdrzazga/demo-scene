class SewerFinds {
    constructor(dice, fugitive) {
        this.dice = dice;
        this.traceTexts = [
            `a ${fugitive.scaleColor} scale`,
            `a ${fugitive.footprint} wet footprint with three claws`,
            'a dropped knife, still sharp',
            'a half-eaten rat, bitten by a kobold'
        ];
        this.rubbish = ['rat dung', 'rotten rags', 'moldy food leavings', 'the corpse of a dead cat'];
    }

    roll(tracesFound) {
        const roll = this.dice.roll(6);
        return { roll, ...this.findFor(roll, tracesFound) };
    }

    findFor(roll, tracesFound) {
        if (roll <= 3) return { trace: true, text: this.traceTexts[tracesFound % this.traceTexts.length] };
        return { trace: false, text: this.dice.pick(this.rubbish) };
    }
}
