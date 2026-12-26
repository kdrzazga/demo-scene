class TrapTable {
    constructor(dice) {
        this.dice = dice;
        this.traps = [
            { name: 'Gas', text: 'Something hisses. Everyone chokes', damage: '1d4', hitsEveryone: true },
            { name: 'Slippery stones', text: 'The stones are covered in slime', damage: '1d4', difficulty: 12 },
            { name: 'Sudden flood', text: 'A wall of dirty water. It washes everything away', damage: '1d4', difficulty: 10, hitsEveryone: true, preventsSearch: true },
            { name: 'Rusty grate', text: 'A grate breaks under someone\'s boots', damage: '1d6' },
            { name: 'Bandits\' snare', text: 'A rope tightens around someone\'s ankle', damage: '1d6', difficulty: 13, isSnare: true },
            { name: 'Sewage', text: 'Someone is dirty up to the neck. "That will not wash off before Heniek\'s inspection"' }
        ];
    }

    spring(guards) {
        const roll = this.dice.roll(this.traps.length);
        const trap = this.traps[roll - 1];
        const victims = trap.hitsEveryone ? guards : [this.dice.pick(guards)];
        return { ...trap, roll, hits: victims.map(victim => this.hit(trap, victim)) };
    }

    hit(trap, victim) {
        const check = trap.difficulty ? this.dice.check(victim.saves.dexterity, trap.difficulty) : null;
        const isCaught = !check?.isSuccess;
        const damage = trap.damage && isCaught ? this.dice.rollFormula(trap.damage) : 0;
        victim.takeDamage(damage);
        if (trap.isSnare && isCaught) victim.isSnared = true;
        return { target: victim, check, damage, hpAfter: victim.hp };
    }
}
