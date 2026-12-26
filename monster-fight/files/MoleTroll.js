class MoleTroll extends Monster {
    constructor(basicHp = 10) {
        super('Mole Troll', basicHp + 3);
        this.power = '2 S: digs a free trap on a chosen field. 4 S: digs 2 traps.';
    }

    trapsFor(specialCount) {
        return Math.min(2, Math.floor(specialCount / 2));
    }

    describeSpecial(specialCount) {
        const traps = this.trapsFor(specialCount);
        return traps > 0
            ? `${specialCount} S let ${this.name} dig ${traps} free trap${traps === 1 ? '' : 's'}`
            : `Nothing yet: ${this.name} needs 2 S to dig a trap`;
    }
}
