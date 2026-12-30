class Guard extends Fighter {
    constructor(profile) {
        super(profile);
        this.isGuard = true;
        this.deathNote = 'Dead for good';
        this.passivePerception = profile.passivePerception;
        this.skills = profile.skills;
        this.hasSneakAttack = Boolean(profile.hasSneakAttack);
        this.supplies = { ...profile.supplies };
        this.amulet = null;
        this.specialSupplyNames = { smokeGrenade: 'smoke grenades', poisonGrenade: 'poison grenades', fireballScroll: 'fireball scrolls', protectionScroll: 'protection' };
        this.isSnared = false;
    }

    perception() {
        return this.passivePerception - 10;
    }

    canRepelMagic() {
        return this.amulet !== null && this.amulet.canRepel();
    }

    supplyOf(abilityKey) {
        return this.supplies[abilityKey] ?? 0;
    }

    describeSpecialSupplies() {
        return Object.keys(this.specialSupplyNames)
            .filter(key => this.supplyOf(key) > 0)
            .map(key => `${this.specialSupplyNames[key]} ${this.supplyOf(key)}`)
            .join(', ');
    }

    spend(abilityKey) {
        this.supplies[abilityKey]--;
    }

    switchRow() {
        this.row = this.row === 1 ? 2 : 1;
    }
}
