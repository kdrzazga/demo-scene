class Hero extends Combatant {
    constructor(profile) {
        super(profile);
        this.isHero = true;
        this.deathNote = 'Dead for good';
        this.ringDifficulty = 12;
        this.isMercenary = profile.isMercenary;
        this.description = profile.description;
        this.supplies = { ...profile.supplies };
        this.perception = profile.perception;
        this.arcana = profile.arcana;
        this.intelligence = profile.intelligence ?? 0;
        this.mining = profile.mining;
        this.vials = [];
        this.isServant = Boolean(profile.isServant);
        this.master = null;
        this.isNecromancer = false;
        this.criticalShare = 0.25;
        this.strength = profile.strength ?? null;
        this.honorableWins = 0;
        this.winsPerBonus = 3;
        this.strengthBonus = 3;
    }

    takeDamage(amount) {
        const vial = this.vials.find(candidate => candidate.canAbsorb());
        if (!vial || amount === 0) return super.takeDamage(amount);
        vial.absorb();
        this.vials = this.vials.filter(candidate => candidate.portions > 0);
        return 0;
    }

    areVialsOpen() {
        return this.vials.every(vial => vial.canAbsorb());
    }

    describeCorks() {
        if (this.areVialsOpen()) return 'open';
        return this.vials.some(vial => vial.canAbsorb()) ? 'some open' : 'corked';
    }

    toggleCorks() {
        const isCorked = this.areVialsOpen();
        this.vials.forEach(vial => {
            vial.isCorked = isCorked;
        });
    }

    describeVials() {
        const portions = this.vials.reduce((sum, vial) => sum + vial.portions, 0);
        const count = this.vials.length === 1 ? '1 vial' : `${this.vials.length} vials`;
        return `${count}, ${portions} hits, ${this.describeCorks()}`;
    }

    leaveBattle() {
        this.isDefending = false;
        this.isInvisible = false;
        this.poisonTurnsLeft = 0;
        this.gazeFailures = 0;
        this.losesTurn = false;
        this.isPetrified = false;
        this.turnsTaken = 0;
        this.clearSpells();
        this.wieldedWeapon = this.weapons[0];
    }

    canBeHealed() {
        return this.isWounded() && !this.isServant;
    }

    hasLostMaster() {
        return this.isAlive() && this.master !== null && !this.master.isAlive();
    }

    becomeNecromancer() {
        this.isNecromancer = true;
        this.look = 'necromancer';
        this.description = 'Human Necromancer, Neutral Evil';
        this.supplies.holyWater = 0;
        this.weapons = this.weapons.map(weapon =>
            weapon.saveDifficulty ? { ...weapon, name: 'Dark Flame', damage: '2d6' } : weapon);
        this.wieldedWeapon = this.weapons[0];
    }

    winHonorably() {
        this.honorableWins++;
        const isRewarded = this.honorableWins % this.winsPerBonus === 0;
        if (isRewarded) this.gainStrength(this.strengthBonus);
        return isRewarded;
    }

    gainStrength(amount) {
        const modifierOf = strength => Math.floor((strength - 10) / 2);
        const gain = modifierOf(this.strength + amount) - modifierOf(this.strength);
        this.strength += amount;
        this.weapons = this.weapons.map(weapon => ({
            ...weapon,
            attackBonus: weapon.attackBonus + gain,
            damage: weapon.damage.replace(/\d+$/, bonus => Number(bonus) + gain)
        }));
        this.wieldedWeapon = this.weapons[0];
    }

    supplyOf(abilityKey) {
        return this.supplies[abilityKey] ?? 0;
    }

    spend(abilityKey) {
        this.supplies[abilityKey]--;
    }

    lookForRings(dice) {
        return dice.check(this.perception, this.ringDifficulty);
    }

    isCloseToDeath() {
        return this.isAlive() && this.hp <= this.maxHp * this.criticalShare;
    }

    switchRow() {
        if (this.isMercenary) this.row = this.row === 1 ? 2 : 1;
    }
}
