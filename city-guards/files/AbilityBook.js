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
        this.protectedRounds = 3;
        this.protection = {
            key: 'protectionScroll',
            label: 'Protection scroll',
            findTargets: guard => guard.isInvincible() ? [] : [guard]
        };
        this.areaAbilities = [
            {
                key: 'smokeGrenade',
                label: 'Smoke grenade',
                isArea: true,
                findTargets: guard => this.battle.livingOpponentsOf(guard)
            },
            {
                key: 'poisonGrenade',
                label: 'Poison grenade',
                isArea: true,
                findTargets: guard => this.battle.livingOpponentsOf(guard)
            },
            {
                key: 'fireballScroll',
                label: 'Fireball scroll',
                isArea: true,
                findTargets: guard => this.battle.livingOpponentsOf(guard)
            }
        ];
    }

    healingFor(guard) {
        return this.usableBy(guard, this.abilities);
    }

    availableFor(guard) {
        return this.usableBy(guard, [...this.abilities, this.protection, ...this.areaAbilities]);
    }

    usableBy(guard, abilities) {
        return abilities
            .map(ability => ({ ...ability, uses: guard.supplyOf(ability.key), targets: ability.findTargets(guard) }))
            .filter(ability => ability.uses > 0 && ability.targets.length > 0);
    }

    protect(guard) {
        const turnBeingPlayed = 1;
        guard.protectedTurns = this.protectedRounds + turnBeingPlayed;
        return { type: 'protection', fighter: guard, rounds: this.protectedRounds };
    }

    use(ability, guard, target) {
        guard.spend(ability.key);
        if (ability.isArea) return this.battle.areaAttacks.use(ability.key, guard, target);
        if (ability.key === this.protection.key) return this.protect(guard);
        const amount = target.heal(this.battle.dice.rollFormula(ability.formula));
        return { type: 'heal', user: guard, target, label: ability.label, amount, hpAfter: target.hp };
    }
}
