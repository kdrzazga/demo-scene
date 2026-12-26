class BlowCard extends Card {
    constructor() {
        super('Blow', 3);
        this.damage = 2;
    }

    play(duel) {
        duel.hitOpponent(this.damage);
    }
}
