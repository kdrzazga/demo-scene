class Fighter {
    constructor(profile) {
        this.key = profile.key;
        this.name = profile.name;
        this.description = profile.description;
        this.look = profile.look;
        this.maxHp = profile.maxHp;
        this.hp = profile.maxHp;
        this.armorClass = profile.armorClass;
        this.initiative = profile.initiative;
        this.saves = profile.saves;
        this.weapons = profile.weapons;
        this.row = profile.row;
        this.isGuard = false;
        this.deathNote = 'Dead';
        this.clearBattleEffects();
    }

    clearBattleEffects() {
        this.isDefending = false;
        this.isHidden = false;
        this.isHoldingBack = false;
        this.hexedTurns = 0;
        this.poisonedTurns = 0;
        this.smokedTurns = 0;
        this.protectedTurns = 0;
        this.isBurned = false;
    }

    isAlive() {
        return this.hp > 0;
    }

    isWounded() {
        return this.isAlive() && this.hp < this.maxHp;
    }

    isInvincible() {
        return this.protectedTurns > 0;
    }

    canRepelMagic() {
        return false;
    }

    takeDamage(amount) {
        this.hp = Math.max(0, this.hp - amount);
    }

    heal(amount) {
        const healed = Math.min(amount, this.maxHp - this.hp);
        this.hp += healed;
        return healed;
    }

    describeEffects() {
        return [
            this.isInvincible() && `invincible (${this.protectedTurns})`,
            this.isDefending && 'defending',
            this.isHidden && 'hidden',
            this.isHoldingBack && 'holding back',
            this.poisonedTurns > 0 && 'poisoned',
            this.smokedTurns > 0 && `in smoke (${this.smokedTurns})`,
            this.hexedTurns > 0 && `hexed (${this.hexedTurns})`
        ].filter(Boolean).join(', ');
    }
}
