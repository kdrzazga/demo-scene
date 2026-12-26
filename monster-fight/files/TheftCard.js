class TheftCard extends Card {
    constructor() {
        super('Theft', 5);
    }

    choices(duel) {
        const thief = duel.activePlayer.monster;
        return duel.opponent.monster.permanentCards
            .filter(card => !thief.hasCard(card.name))
            .map(card => ({ card }));
    }

    play(duel, { card }) {
        duel.opponent.monster.removeCard(card);
        duel.activePlayer.monster.addCard(card);
    }
}
