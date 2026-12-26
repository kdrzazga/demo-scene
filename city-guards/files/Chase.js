class Chase {
    constructor(dice) {
        this.dice = dice;
        this.guards = new GuardCatalog().createSquad();
        this.guards.forEach(guard => {
            guard.deathNote = 'Unconscious';
        });
        this.encounters = [
            { key: 'giantRat', count: 2 },
            { key: 'ratSwarm', count: 1 },
            { key: 'spider', count: 3 }
        ];
        this.gasDamage = '1d4';
        this.lowestHp = 1;
    }

    rollMonsters() {
        const { key, count } = this.dice.pick(this.encounters);
        return new Bestiary().createGroup(key, count);
    }

    regroup() {
        for (const guard of this.guards) {
            guard.clearBattleEffects();
            guard.hp = Math.max(this.lowestHp, guard.hp);
        }
    }

    breatheGas() {
        return this.guards.map(guard => {
            const damage = Math.min(this.dice.rollFormula(this.gasDamage), guard.hp - this.lowestHp);
            guard.takeDamage(damage);
            return { target: guard, damage, hpAfter: guard.hp };
        });
    }

    isExhausted() {
        return this.guards.every(guard => guard.hp === this.lowestHp);
    }
}
