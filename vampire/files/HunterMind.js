class HunterMind extends VampireMind {
    constructor(fight, random) {
        super(fight, random);
        this.plans = {};
        this.zombieKillValue = 0.05;
        this.loyalty = 0.1;
        this.frailHp = 4;
    }

    planHunters() {
        const hunters = this.fight.activeHunters();
        this.plans = Object.fromEntries(hunters.map(hunter => [hunter.key, []]));
        for (let step = 0; step < this.fight.actionsPerClash; step += 1) {
            const options = this.listOptions(step);
            const previousChip = step === 0 ? this.fight.previousVampireChip : null;
            const escapeValue = this.valueOfEscape(options, previousChip, step);
            const rehearsal = this.rehearse(options, escapeValue, previousChip);
            hunters.forEach((hunter, index) => {
                this.plans[hunter.key].push(this.pick(rehearsal.chips[index], rehearsal.chipWeights[index]));
            });
        }
        return this.plans;
    }

    hunterChips(hunter) {
        const planned = this.plans[hunter.key];
        return super.hunterChips(hunter).filter(chip => this.fight.copiesLeft(hunter, chip) > planned.filter(other => other === chip).length);
    }

    payoff(hunter, hunterChip, option, escapeValue, previousChip) {
        const value = super.payoff(hunter, hunterChip, option, escapeValue, previousChip);
        if (hunterChip === 'hunter-escape') {
            return value + (hunter.hp <= this.frailHp ? -this.loyalty : this.loyalty);
        }
        const zombie = this.fight.chipCanBeIntercepted(hunterChip) ? this.fight.zombieBlocking(hunter) : null;
        const damage = zombie ? Math.min(this.fight.zombieDamage(hunterChip), zombie.hp) : 0;
        return value - this.zombieKillValue * damage / this.fight.zombieMaxHp;
    }
}
