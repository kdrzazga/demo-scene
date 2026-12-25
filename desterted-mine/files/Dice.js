class Dice {
    constructor(random = Math.random) {
        this.random = random;
    }

    roll(sides) {
        return Math.floor(this.random() * sides) + 1;
    }

    rollFormula(formula, diceMultiplier = 1) {
        const [, count, sides, bonus] = /^(\d+)d(\d+)([+-]\d+)?$/.exec(formula);
        let total = Number(bonus ?? 0);
        for (let rolled = 0; rolled < Number(count) * diceMultiplier; rolled++) {
            total += this.roll(Number(sides));
        }
        return total;
    }

    rollD20(hasAdvantage = false, hasDisadvantage = false) {
        if (hasAdvantage === hasDisadvantage) {
            const natural = this.roll(20);
            return { rolls: [natural], natural };
        }
        const rolls = [this.roll(20), this.roll(20)];
        return { rolls, natural: hasAdvantage ? Math.max(...rolls) : Math.min(...rolls) };
    }

    check(bonus, difficulty, hasAdvantage = false) {
        const { rolls, natural } = this.rollD20(hasAdvantage);
        const total = natural + bonus;
        return { rolls, natural, bonus, total, difficulty, isSuccess: total >= difficulty };
    }

    pick(items) {
        return items[this.roll(items.length) - 1];
    }

    pickSeveral(items, count) {
        const left = [...items];
        const picked = [];
        while (picked.length < count && left.length > 0) {
            const item = this.pick(left);
            picked.push(item);
            left.splice(left.indexOf(item), 1);
        }
        return picked;
    }
}
