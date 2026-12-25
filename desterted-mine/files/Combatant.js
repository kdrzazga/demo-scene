class Combatant {
    constructor(profile) {
        this.key = profile.key;
        this.name = profile.name;
        this.look = profile.look;
        this.maxHp = profile.maxHp;
        this.hp = profile.maxHp;
        this.baseArmorClass = profile.armorClass;
        this.dexterity = profile.dexterity;
        this.constitution = profile.constitution ?? 0;
        this.initiative = profile.initiative;
        this.weapons = profile.weapons;
        this.wieldedWeapon = profile.weapons[0];
        this.row = profile.row;
        this.passives = profile.passives ?? [];
        this.isBoss = Boolean(profile.isBoss);
        this.isHero = false;
        this.deathNote = 'Destroyed';
        this.isMercenary = false;
        this.isDefending = false;
        this.isInvisible = false;
        this.hasPoisonedWeapon = false;
        this.poisonTurnsLeft = 0;
        this.gazeFailures = 0;
        this.losesTurn = false;
        this.isPetrified = false;
        this.whirlwind = profile.whirlwind ?? null;
        this.turnsTaken = 0;
        this.clearSpells();
    }

    clearSpells() {
        this.shieldBonus = 0;
        this.damageShare = 1;
        this.isSlowed = false;
        this.paralyzedTurns = 0;
    }

    describeSpells() {
        return [
            this.shieldBonus > 0 && `magic shield +${this.shieldBonus}`,
            this.damageShare < 1 && 'weakened',
            this.isSlowed && 'slowed',
            this.paralyzedTurns > 0 && 'paralyzed'
        ].filter(Boolean).join(', ');
    }

    isWhirlwindDue() {
        return this.isDue(this.whirlwind);
    }

    isDue(specialAttack) {
        if (specialAttack === null) return false;
        const turnsSinceFirst = this.turnsTaken - specialAttack.firstTurn;
        return turnsSinceFirst >= 0 && turnsSinceFirst % specialAttack.everyTurns === 0;
    }

    isStanding() {
        return this.isAlive() && !this.isPetrified;
    }

    isAlive() {
        return this.hp > 0;
    }

    armorClass() {
        return (this.wieldedWeapon.armorClass ?? this.baseArmorClass) + this.shieldBonus;
    }

    takeDamage(amount) {
        this.hp = Math.max(0, this.hp - amount);
        return amount;
    }

    heal(amount) {
        const healed = Math.min(amount, this.maxHp - this.hp);
        this.hp += healed;
        return healed;
    }

    isWounded() {
        return this.isAlive() && this.hp < this.maxHp;
    }

    hasPassive(passive) {
        return this.passives.includes(passive);
    }
}
