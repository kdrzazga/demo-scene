class TrapCard extends Card {
    constructor() {
        super('Trap', 1);
    }

    choices(duel) {
        return duel.trapChoices();
    }

    play(duel, { colour, field }) {
        duel.tracks[colour].setTrap(field, duel.activePlayer);
    }
}
