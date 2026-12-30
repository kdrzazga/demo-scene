class GoldenDuck extends Monster {
    constructor(basicHp = 10) {
        super('Golden Duck', basicHp - 2);
        this.power = '2 S: the first card bought this turn costs 2 less. 4 S: it costs 4 less.';
    }

    discountFor(specialCount) {
        return 2 * Math.min(2, Math.floor(specialCount / 2));
    }

    describeSpecial(specialCount) {
        const discount = this.discountFor(specialCount);
        return discount > 0
            ? `${specialCount} S make the first card ${this.name} buys this turn ${discount} energy cheaper`
            : `Nothing yet: ${this.name} needs 2 S for a cheaper card`;
    }
}
