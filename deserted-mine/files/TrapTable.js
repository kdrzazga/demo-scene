class TrapTable {
    constructor(dice) {
        this.dice = dice;
        this.slipDifficulty = 10;
        this.gas = { name: 'Methane', text: 'Fumes fill the chamber', strike: hero => this.strikeUnarmored(hero) };
        this.arrow = { name: 'Arrow', text: 'An arrow flies out of the dark', strike: hero => this.strikeUnarmored(hero) };
        this.stone = { name: 'Falling stone', text: 'A stone breaks off the ceiling', strike: hero => this.strikeUnarmored(hero) };
        this.dung = { name: 'Goblin dung', text: 'Someone steps in goblin dung', strike: hero => this.strikeSlipping(hero) };
    }

    spring(expedition) {
        const victimRoll = this.rollVictim(expedition);
        const isForEveryone = victimRoll >= 11;
        const trapRoll = isForEveryone ? null : this.dice.roll(6);
        const trap = isForEveryone ? this.gas : [this.arrow, this.stone, this.dung][Math.ceil(trapRoll / 2) - 1];
        const victims = isForEveryone ? expedition.livingPeople() : [this.victimFor(expedition, victimRoll)];
        return { victimRoll, trapRoll, name: trap.name, text: trap.text, hits: victims.map(trap.strike) };
    }

    rollVictim(expedition) {
        let roll;
        do {
            roll = this.dice.roll(12);
        } while (roll < 11 && !this.victimFor(expedition, roll));
        return roll;
    }

    victimFor(expedition, roll) {
        const hero = roll <= 8
            ? expedition.mercenaries[Math.ceil(roll / 2) - 1]
            : expedition.heroes.find(candidate => candidate.key === (roll === 9 ? 'durgin' : 'tolek'));
        return hero?.isAlive() ? hero : null;
    }

    strikeUnarmored(hero) {
        if (hero.hasPassive('knightsArmor')) return this.result(hero, 0, { isBlocked: true });
        return this.result(hero, 1);
    }

    strikeSlipping(hero) {
        const check = this.dice.check(hero.dexterity, this.slipDifficulty);
        const damage = check.isSuccess ? 0 : this.dice.rollFormula('1d2-1');
        return this.result(hero, damage, { check });
    }

    result(target, damage, details = {}) {
        const dealt = target.takeDamage(damage);
        return { target, damage, isAbsorbed: damage > 0 && dealt === 0, hpAfter: target.hp, ...details };
    }
}
