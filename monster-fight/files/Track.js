class Track {
    constructor(colour) {
        this.colour = colour;
        this.fieldCount = 15;
        this.position = 8;
        this.diceForFirstField = 3;
        this.traps = [];
    }

    fieldsFor(matchingDice) {
        return Math.max(0, matchingDice - this.diceForFirstField + 1);
    }

    step(direction) {
        this.position = Math.min(this.fieldCount, Math.max(1, this.position + direction));
    }

    isAtEdge(direction) {
        return this.position === (direction < 0 ? 1 : this.fieldCount);
    }

    fieldsFreeForTrap() {
        const innerFields = Array.from({ length: this.fieldCount - 2 }, (_, index) => index + 2);
        return innerFields.filter(field => field !== this.position && !this.traps.some(trap => trap.field === field));
    }

    setTrap(field, owner) {
        this.traps.push({ field, owner });
    }

    springTrap() {
        const sprung = this.traps.find(trap => trap.field === this.position);
        this.traps = this.traps.filter(trap => trap !== sprung);
        return sprung;
    }
}
