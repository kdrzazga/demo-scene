class DonkeyMonkey extends Monster {
    constructor(basicHp = 10) {
        super('Donkey Monkey', basicHp + 1);
        this.power = '3 S or more: extra tosses and white dice next turn.';
        this.bonusSteps = [
            { specials: 6, bonus: { extraTosses: 2, whiteDice: 2 } },
            { specials: 5, bonus: { extraTosses: 1, whiteDice: 2 } },
            { specials: 4, bonus: { extraTosses: 1, whiteDice: 1 } },
            { specials: 3, bonus: { extraTosses: 1, whiteDice: 0 } }
        ];
    }

    describeSpecial(specialCount) {
        const nextStep = this.bonusSteps.findLast(step => step.specials > specialCount);
        const current = this.describeBonus(this.bonusFor(specialCount));
        const next = nextStep ? `${nextStep.specials} S would give ${this.describeBonus(nextStep.bonus)}` : '';
        return current
            ? [`${specialCount} S give ${this.name} ${current} next turn`, next].filter(Boolean).join('\n')
            : `Nothing yet: ${next} next turn`;
    }

    describeBonus({ extraTosses, whiteDice }) {
        return [
            extraTosses > 0 ? `+${extraTosses} ${extraTosses === 1 ? 'toss' : 'tosses'}` : '',
            whiteDice > 0 ? `+${whiteDice} white ${whiteDice === 1 ? 'die' : 'dice'}` : ''
        ].filter(Boolean).join(', ');
    }

    bonusFor(specialCount) {
        return this.bonusSteps.find(step => specialCount >= step.specials)?.bonus ?? this.noBonus();
    }
}
