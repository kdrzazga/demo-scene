class Branch {
    constructor(key, dice) {
        this.key = key;
        this.dice = dice;
        this.encounterTable = new EncounterTable(dice);
        this.name = this.encounterTable.nameOf(key);
        this.highestTrapRoll = 3;
        this.length = this.encounterTable.rollLength(key);
        this.chambers = [];
        this.chamber = null;
    }

    goDeeper() {
        const knownChamber = this.chambers[this.chamber ? this.chamber.number : 0];
        if (!knownChamber) {
            this.enterNextChamber();
            return true;
        }
        this.chamber = knownChamber;
        return false;
    }

    returnToEntrance() {
        this.chamber = null;
    }

    enterNextChamber() {
        const number = this.chambers.length + 1;
        this.chamber = new Chamber(number, number === this.length);
        this.chambers.push(this.chamber);
        if (this.rollForMonsters()) {
            this.encounterTable.populate(this.key, this.chamber);
        } else {
            this.chamber.trapRoll = this.dice.roll(10);
            this.chamber.hasTrap = this.chamber.trapRoll <= this.highestTrapRoll;
        }
        this.encounterTable.addRats(this.key, this.chamber);
        return this.chamber;
    }

    rollForMonsters() {
        if (this.chamber.isLast || this.encounterTable.isFixed(this.key, this.chamber.number)) return true;
        this.chamber.monsterRoll = this.dice.roll(3);
        return this.chamber.monsterRoll === 1;
    }

    isClear() {
        return this.chambers.length === this.length && !this.chambers[this.length - 1].hasMonsters();
    }
}
