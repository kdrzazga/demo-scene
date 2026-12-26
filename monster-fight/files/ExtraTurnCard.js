class ExtraTurnCard extends Card {
    constructor() {
        super('Extra turn', 6);
    }

    choices(duel) {
        return duel.isExtraTurn || duel.hasExtraTurnComing ? [] : [{}];
    }

    play(duel) {
        duel.hasExtraTurnComing = true;
    }
}
