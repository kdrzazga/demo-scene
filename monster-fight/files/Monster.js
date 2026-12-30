class Monster {
    constructor(name, maxHp) {
        this.name = name;
        this.maxHp = maxHp;
        this.hp = maxHp;
        this.energy = 0;
        this.permanentCards = [];
        this.nextTurnBonus = this.noBonus();
        this.lostRetosses = 0;
        this.cardDiscount = 0;
    }

    isDead() {
        return this.hp === 0;
    }

    wound(damage) {
        this.hp = Math.max(0, this.hp - damage);
    }

    heal(amount) {
        this.hp = Math.min(this.maxHp, this.hp + amount);
    }

    gainEnergy(amount) {
        this.energy += amount;
    }

    payEnergy(amount) {
        this.energy -= amount;
    }

    addCard(card) {
        this.permanentCards.push(card);
    }

    removeCard(card) {
        this.permanentCards = this.permanentCards.filter(owned => owned !== card);
    }

    hasCard(name) {
        return this.permanentCards.some(card => card.name === name);
    }

    extraWhiteDice() {
        return this.permanentCards.reduce((total, card) => total + card.extraWhiteDice, 0);
    }

    extraAttack() {
        return this.permanentCards.reduce((total, card) => total + card.extraAttack, 0);
    }

    findShield() {
        return this.permanentCards.find(card => card.blocksHit);
    }

    describeSpecial(specialCount) {
        return `${this.name} has no use for S`;
    }

    canMoveTrack(specialCount) {
        return false;
    }

    gazeFor(specialCount) {
        return 0;
    }

    discountFor(specialCount) {
        return 0;
    }

    drainFor(specialCount) {
        return 0;
    }

    trapsFor(specialCount) {
        return 0;
    }

    noBonus() {
        return { extraTosses: 0, whiteDice: 0 };
    }

    bonusFor(specialCount) {
        return this.noBonus();
    }

    storeSpecial(specialCount) {
        this.nextTurnBonus = this.bonusFor(specialCount);
    }

    takeTurnBonus() {
        const bonus = this.nextTurnBonus;
        this.nextTurnBonus = this.noBonus();
        return bonus;
    }
}
