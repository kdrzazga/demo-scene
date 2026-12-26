class WawelDragon extends Monster {
    constructor(basicHp = 10) {
        super('Wawel Dragon', basicHp);
        this.specialsForMove = 2;
        this.power = '2 S: moves the red or blue indicator by 1 field.';
    }

    describeSpecial(specialCount) {
        return this.canMoveTrack(specialCount)
            ? `${specialCount} S let ${this.name} move the red or blue indicator by 1 field`
            : `Nothing yet: ${this.name} needs ${this.specialsForMove} S to move an indicator`;
    }

    canMoveTrack(specialCount) {
        return specialCount >= this.specialsForMove;
    }
}
