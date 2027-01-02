class Combatant {
    constructor(profile) {
        this.key = profile.key;
        this.name = profile.name;
        this.maxHp = profile.maxHp;
        this.chipCopies = profile.chipCopies;
        this.traits = profile.traits ?? {};
        this.hp = profile.maxHp;
        this.infected = false;
        this.wounds = [];
        this.healingLeft = 0;
        this.stolenChips = {};
    }

    loseChip(key) {
        this.stolenChips[key] = (this.stolenChips[key] ?? 0) + 1;
    }

    isAlive() {
        return this.hp > 0;
    }

    changeHp(amount) {
        this.hp = Math.max(0, Math.min(this.maxHp, this.hp + amount));
    }

    bleedingPerTurn() {
        return this.wounds.length;
    }

    addWound(turns) {
        this.wounds.push(turns);
    }

    bleed() {
        const loss = this.bleedingPerTurn();
        this.changeHp(-loss);
        this.wounds = this.wounds.map(turns => turns - 1).filter(turns => turns > 0);
        return loss;
    }

    allowHealing(amount) {
        this.healingLeft = amount;
    }

    healingRoom() {
        return this.isAlive() ? Math.max(0, Math.min(this.healingLeft, this.maxHp - 1 - this.hp)) : 0;
    }

    heal(amount) {
        const gain = Math.min(amount, this.healingRoom());
        this.hp += gain;
        this.healingLeft -= gain;
        return gain;
    }

    restore() {
        this.hp = this.maxHp;
        this.infected = false;
        this.wounds = [];
        this.healingLeft = 0;
        this.stolenChips = {};
    }
}
