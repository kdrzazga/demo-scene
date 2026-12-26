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

    spend(abilityKey) {
        this.supplies[abilityKey]--;
    }

    switchRow() {
        this.row = this.row === 1 ? 2 : 1;
    }
}
