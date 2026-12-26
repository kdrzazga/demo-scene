class PullCard extends Card {
    constructor(name, colour) {
        super(name, 2);
        this.colour = colour;
    }

    play(duel) {
        duel.moveIndicator(duel.tracks[this.colour], 1);
    }
}
