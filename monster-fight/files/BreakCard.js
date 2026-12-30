class BreakCard extends Card {
    constructor() {
        super('Break', 3);
    }

    choices(duel) {
        return duel.opponent.monster.permanentCards.map(card => ({ card }));
    }

    play(duel, { card }) {
        duel.discardPermanent(duel.opponent, card);
    }
}
