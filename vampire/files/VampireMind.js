class VampireMind {
    constructor(fight, random) {
        this.fight = fight;
        this.random = random;
        this.rehearsals = 800;
        this.hunterTeamHp = new CharacterCatalog(fight.ruleset).hunters.reduce((sum, hunter) => sum + hunter.maxHp, 0);
        this.biteLoss = fight.ruleset.bitesBleed ? 2 : 0;
        this.knockOutValue = 0.15;
        this.infectionValue = 0.015;
        this.pride = 0.3;
        this.repelValuePerAction = 0.04;
        this.scareThrift = 0.1;
    }

    placeZombies() {
        const ranked = this.fight.activeHunters().map(hunter => ({ key: hunter.key, appeal: this.random() }));
        ranked.sort((first, second) => second.appeal - first.appeal);
        this.fight.placeZombies(ranked.map(entry => entry.key));
    }

    planClash() {
        const plan = [];
        let previousChip = this.fight.previousVampireChip;
        for (let step = 0; step < this.fight.actionsPerClash; step += 1) {
            const choice = this.chooseAction(plan.map(planned => planned.chip), previousChip);
            plan.push(choice);
            previousChip = choice.chip;
        }
        return plan;
    }

    chooseAction(plannedChips, previousChip) {
        const options = this.listOptions(plannedChips.length).filter(option => this.copiesAfter(plannedChips, option.chip) > 0);
        const escapeValue = this.valueOfEscape(options, previousChip, plannedChips.length);
        return this.pick(options, this.rehearse(options, escapeValue, previousChip).weights);
    }

    valueOfEscape(options, previousChip, plannedCount) {
        const fightingOptions = options.filter(option => option.chip !== 'vampire-escape');
        const expectedPerAction = this.rehearse(fightingOptions, 0, previousChip).value;
        const laterActions = this.fight.actionsLeft() - plannedCount - 1;
        const health = this.fight.vampire.hp / this.fight.vampire.maxHp;
        return -expectedPerAction * laterActions - this.pride * health;
    }

    hunterChips(hunter) {
        return this.fight.availableChips(hunter);
    }

    copiesAfter(plannedChips, chip) {
        return this.fight.copiesLeft(this.fight.vampire, chip) - plannedChips.filter(planned => planned === chip).length;
    }

    listOptions(step) {
        const hunterKeys = this.fight.targetableHunters(step).map(hunter => hunter.key);
        const options = [];
        for (const chip of this.fight.availableChips(this.fight.vampire)) {
            for (const targets of this.combinations(hunterKeys, this.fight.targetCount(chip, step))) {
                options.push({ chip, targets });
            }
        }
        return options;
    }

    combinations(items, size) {
        if (size === 0) {
            return [[]];
        }
        return items.flatMap((item, index) => this.combinations(items.slice(index + 1), size - 1).map(rest => [item, ...rest]));
    }

    rehearse(options, escapeValue, previousChip) {
        const hunters = this.fight.activeHunters();
        const chips = hunters.map(hunter => this.hunterChips(hunter));
        const payoffs = hunters.map((hunter, hunterIndex) => chips[hunterIndex]
            .map(chip => options.map(option => this.payoff(hunter, chip, option, escapeValue, previousChip))));
        const optionTotals = options.map(() => 0);
        const chipTotals = payoffs.map(rows => rows.map(() => 0));
        const weights = options.map(() => 0);
        const chipWeights = payoffs.map(rows => rows.map(() => 0));
        const bonus = options.map(option => option.chip === 'vampire-escape' ? escapeValue : 0);
        let total = 0;
        for (let round = 0; round < this.rehearsals; round += 1) {
            payoffs.forEach((rows, hunterIndex) => {
                const chipIndex = this.indexOfLowest(chipTotals[hunterIndex]);
                chipWeights[hunterIndex][chipIndex] += 1;
                rows[chipIndex].forEach((value, optionIndex) => { optionTotals[optionIndex] += value; });
            });
            const combined = optionTotals.map((value, index) => value + bonus[index] * (round + 1));
            const bestOption = this.indexOfHighest(combined);
            weights[bestOption] += 1;
            total = combined[bestOption] / (round + 1);
            payoffs.forEach((rows, hunterIndex) => {
                rows.forEach((row, chipIndex) => { chipTotals[hunterIndex][chipIndex] += row[bestOption]; });
            });
        }
        return { weights, value: total, chips, chipWeights };
    }

    payoff(hunter, hunterChip, option, escapeValue, previousChip) {
        const fight = this.fight;
        if (option.chip === 'scare' && option.targets.includes(hunter.key)) {
            const lastBlow = fight.unstoppableChips.includes(hunterChip) ? fight.matrix.lookup(fight.isNight, hunterChip, option.chip).vampireLoss : 0;
            return this.repelValuePerAction * Math.max(0, fight.actionsLeft() - 1) - this.scareThrift - lastBlow / fight.vampire.maxHp;
        }
        const cell = fight.matrix.lookup(fight.isNight, hunterChip, option.chip);
        const zombie = fight.chipCanBeIntercepted(hunterChip) ? fight.zombieBlocking(hunter) : null;
        const hunterLoss = option.targets.includes(hunter.key) ? Math.min(cell.hunterLoss, hunter.hp) : 0;
        let value = hunterLoss / this.hunterTeamHp - fight.vampireLossFrom(hunterChip, cell, zombie) / fight.vampire.maxHp;
        if (hunterLoss > 0 && hunterLoss >= hunter.hp) {
            value += this.knockOutValue;
        }
        if (hunterLoss > 0 && option.chip === 'teeth') {
            value += fight.teethHealing / fight.vampire.maxHp + this.biteLoss / this.hunterTeamHp;
        }
        if (hunterLoss > 0 && option.chip === 'rats') {
            value += this.infectionValue;
        }
        if (fight.canStake(hunterChip, option.chip, zombie)) {
            value -= fight.stakeChance;
        }
        if (option.chip === 'vampire-escape' && cell.escapeBlocked && !zombie && !fight.vampireEscapeIsCertain(previousChip)) {
            value -= Math.max(0, escapeValue);
        }
        return value;
    }

    indexOfLowest(values) {
        return values.indexOf(Math.min(...values));
    }

    indexOfHighest(values) {
        return values.indexOf(Math.max(...values));
    }

    pick(options, weights) {
        let remaining = this.random() * weights.reduce((sum, weight) => sum + weight, 0);
        for (let index = 0; index < options.length; index += 1) {
            remaining -= weights[index];
            if (remaining < 0) {
                return options[index];
            }
        }
        return options[options.length - 1];
    }
}
