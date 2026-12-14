class Combatant {
    constructor(profile) {
        this.key = profile.key;
        this.name = profile.name;
        this.maxHp = profile.maxHp;
        this.chipCopies = profile.chipCopies;
        this.hp = profile.maxHp;
        this.infected = false;
    }

    isAlive() {
        return this.hp > 0;
    }

    changeHp(amount) {
        this.hp = Math.max(0, Math.min(this.maxHp, this.hp + amount));
    }

    restore() {
        this.hp = this.maxHp;
        this.infected = false;
    }
}
