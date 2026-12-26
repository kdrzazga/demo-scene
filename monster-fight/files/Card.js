class Card {
    constructor(name, cost) {
        this.name = name;
        this.cost = cost;
        this.isPermanent = false;
        this.extraWhiteDice = 0;
        this.extraAttack = 0;
        this.blocksHit = false;
    }

    choices(duel) {
        return [{}];
    }

    play(duel, choice) {
    }
}
