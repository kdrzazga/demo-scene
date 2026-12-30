class AreaAttacks {
    constructor(battle) {
        this.battle = battle;
        this.smokedTurns = 2;
        this.saveDifficulty = 12;
        this.attacks = {
            smokeGrenade: { name: 'Smoke grenade', positions: 3, effect: 'smoke' },
            poisonGrenade: { name: 'Poison smoke grenade', positions: 3, effect: 'poison', save: 'constitution', damage: '2d4' },
            fireballScroll: { name: 'Fireball', positions: 4, effect: 'fire', save: 'dexterity', damage: '3d6' }
        };
    }

    areaFor(key, center) {
        const { positions } = this.attacks[key];
        const line = this.battle.monsters.filter(monster => monster.row === center.row);
        const lastStart = Math.max(0, line.length - positions);
        const start = Math.min(lastStart, Math.max(0, line.indexOf(center) - 1));
        return line.slice(start, start + positions).filter(monster => monster.isAlive());
    }

    use(key, guard, center) {
        const attack = this.attacks[key];
        const targets = this.areaFor(key, center);
        const hits = attack.damage ? this.hurt(attack, guard, targets) : targets.map(target => this.blind(target));
        return { type: 'blast', attacker: guard, name: attack.name, effect: attack.effect, hits };
    }

    blind(target) {
        target.smokedTurns = this.smokedTurns;
        return { target, check: null, damage: 0, hpAfter: target.hp };
    }

    hurt(attack, guard, targets) {
        const fullDamage = this.battle.dice.rollFormula(attack.damage);
        return targets.map(target => {
            const check = this.battle.dice.check(target.saves[attack.save], this.saveDifficulty);
            const damage = check.isSuccess ? Math.floor(fullDamage / 2) : fullDamage;
            if (attack.effect === 'fire') target.isBurned = true;
            if (attack.effect === 'poison' && !check.isSuccess) target.poisonedTurns = 1;
            this.battle.wound(target, damage);
            this.battle.creditDamage(guard, damage);
            return { target, check, damage, hpAfter: target.hp };
        });
    }
}
