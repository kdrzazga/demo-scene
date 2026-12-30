class PermanentCard extends Card {
    constructor(name, cost) {
        super(name, cost);
        this.isPermanent = true;
    }

    choices(duel) {
        return duel.activePlayer.monster.hasCard(this.name) ? [] : [{}];
    }

    play(duel) {
        duel.activePlayer.monster.addCard(this);
    }
}
