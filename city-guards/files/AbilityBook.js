class AbilityBook {
    constructor(battle) {
        this.battle = battle;
        this.abilities = [
            {
                key: 'secondWind',
                label: 'Second Wind',
                formula: '1d10+2',
                findTargets: guard => guard.isWounded() ? [guard] : []
            },
            {
                key: 'healingPotion',
                label: 'Healing potion',
                formula: '2d4+2',
                findTargets: () => this.battle.guards.filter(guard => guard.isWounded())
            }
        ];
    }

    availableFor(guard) {
        return this.abilities
            .map(ability => ({ ...ability, uses: guard.supplyOf(ability.key), targets: ability.findTargets(guard) }))
            .filter(ability => ability.uses > 0 && ability.targets.length > 0);
    }

    use(ability, guard, target) {
        guard.spend(ability.key);
        const amount = target.heal(this.battle.dice.rollFormula(ability.formula));
        return { type: 'heal', user: guard, target, label: ability.label, amount, hpAfter: target.hp };
    }
}
