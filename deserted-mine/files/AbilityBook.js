class AbilityBook {
    constructor(company) {
        this.company = company;
        this.poisonTurns = 3;
        this.bombDamage = '2d6-2';
        this.stalactiteDifficulty = 2;
        this.shieldBonus = 2;
        this.weakenedShare = 0.75;
        this.paralyzedTurns = 2;
        this.healingFormulas = {
            secondWind: '1d10+5',
            holyWater: '1d4+2',
            healingPotion: '1d4+4'
        };
        this.abilities = [
            {
                key: 'secondWind',
                label: 'Second Wind',
                findOwner: hero => hero,
                findTargets: hero => hero.isWounded() ? [hero] : [],
                apply: (hero, target) => this.heal('secondWind', 'Second Wind', hero, target)
            },
            {
                key: 'holyWater',
                label: 'Holy water',
                findOwner: hero => hero,
                findTargets: () => this.company.heroes.filter(hero => hero.canBeHealed()),
                apply: (hero, target) => this.heal('holyWater', 'Holy water', hero, target)
            },
            {
                key: 'ratPoison',
                label: 'Rat poison',
                findOwner: hero => hero,
                findTargets: hero => hero.hasPoisonedWeapon ? [] : [hero],
                apply: hero => this.coatWeapon(hero)
            },
            {
                key: 'invisibility',
                label: 'Scroll of invisibility',
                findOwner: hero => hero,
                findTargets: hero => hero.isInvisible ? [] : [hero],
                apply: hero => this.vanish(hero)
            },
            {
                key: 'produceFlame',
                label: 'Produce Flame',
                countUses: hero => hero.hasPassive('produceFlame') && !this.company.chamber?.isLightTried ? 1 : 0,
                findOwner: hero => hero,
                findTargets: hero => [hero],
                apply: hero => this.lightChamber(hero)
            },
            {
                key: 'magicShield',
                label: 'Magic shield',
                group: 'scroll',
                findOwner: hero => hero,
                findTargets: () => this.company.heroes.filter(hero => hero.isAlive() && hero.shieldBonus === 0),
                apply: (hero, target) => this.castShield(hero, target)
            },
            {
                key: 'weaken',
                label: 'Weaken',
                group: 'scroll',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => this.company.visibleOpponentsOf(hero).filter(target => target.damageShare === 1),
                apply: (hero, target) => this.castWeaken(hero, target)
            },
            {
                key: 'slow',
                label: 'Slow',
                group: 'scroll',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => this.company.visibleOpponentsOf(hero).filter(target => !target.isSlowed),
                apply: (hero, target) => this.castSlow(hero, target)
            },
            {
                key: 'paralyze',
                label: 'Paralyze',
                group: 'scroll',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => this.company.visibleOpponentsOf(hero).filter(target => !target.isBoss && target.paralyzedTurns === 0),
                apply: (hero, target) => this.castParalyze(hero, target)
            },
            {
                key: 'whirlwind',
                label: 'Club whirlwind',
                isHostile: true,
                hasFixedTarget: true,
                countUses: hero => hero.isWhirlwindDue() ? 1 : 0,
                findOwner: hero => hero,
                findTargets: hero => this.company.whirlwindLinesFor(hero).flat(),
                apply: hero => this.company.whirl(hero)
            },
            {
                key: 'bombTop',
                label: 'Toss bomb: top side',
                supply: 'bomb',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => this.company.bombTargets(hero, 'top'),
                apply: hero => this.tossBomb(hero, 'top')
            },
            {
                key: 'bombBottom',
                label: 'Toss bomb: bottom side',
                supply: 'bomb',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => this.company.hasTwoBombSides(hero) ? this.company.bombTargets(hero, 'bottom') : [],
                apply: hero => this.tossBomb(hero, 'bottom')
            },
            {
                key: 'assassinate',
                label: 'Assassinate',
                isHostile: true,
                findOwner: hero => hero,
                findTargets: hero => hero.isInvisible ? this.company.visibleOpponentsOf(hero).filter(target => !target.isBoss) : [],
                apply: (hero, target) => this.assassinate(hero, target)
            },
            {
                key: 'stalactite',
                label: 'Shoot the stalactite',
                isHostile: true,
                hasFixedTarget: true,
                countUses: hero => hero.hasPassive('shootsStalactites') && this.company.chamber.monsterUnderStalactite() ? 1 : 0,
                findOwner: hero => hero,
                findTargets: () => [this.company.chamber.monsterUnderStalactite()],
                apply: (hero, target) => this.shootStalactite(hero, target)
            },
            {
                key: 'healingPotion',
                label: 'Ask Durgin for a potion',
                findOwner: () => this.company.heroes.find(hero => hero.isAlive() && hero.supplyOf('healingPotion') > 0),
                findTargets: () => this.company.heroes.filter(hero => hero.isMercenary && hero.isCloseToDeath()),
                apply: (hero, target) => this.heal('healingPotion', 'Durgin\'s potion', hero, target)
            }
        ];
    }

    availableFor(hero) {
        return this.usableBy(hero, this.abilities);
    }

    healingFor(hero) {
        return this.usableBy(hero, this.abilities.filter(ability => ability.key in this.healingFormulas));
    }

    usableBy(hero, abilities) {
        return abilities
            .map(ability => this.describe(ability, hero))
            .filter(option => option.uses > 0 && option.targets.length > 0);
    }

    describe(ability, hero) {
        const owner = ability.findOwner(hero);
        return {
            key: ability.key,
            label: ability.label,
            isHostile: Boolean(ability.isHostile),
            hasFixedTarget: Boolean(ability.hasFixedTarget),
            group: ability.group ?? null,
            owner,
            uses: this.countUses(ability, owner),
            targets: ability.findTargets(hero)
        };
    }

    countUses(ability, owner) {
        if (!owner) return 0;
        return ability.countUses ? ability.countUses(owner) : owner.supplyOf(ability.supply ?? ability.key);
    }

    use(key, hero, target) {
        const ability = this.abilities.find(candidate => candidate.key === key);
        if (!ability.countUses) ability.findOwner(hero).spend(ability.supply ?? key);
        return ability.apply(hero, target);
    }

    heal(key, label, user, target) {
        const amount = target.heal(this.company.dice.rollFormula(this.healingFormulas[key]));
        return { type: 'heal', user, target, label, amount, hpAfter: target.hp };
    }

    castShield(hero, target) {
        target.shieldBonus = this.shieldBonus;
        return this.describeSpell(hero, target, `+${this.shieldBonus} AC`, `Magic shield: ${target.name} has +${this.shieldBonus} AC until the fight ends`);
    }

    castWeaken(hero, target) {
        target.damageShare = this.weakenedShare;
        return this.describeSpell(hero, target, 'weakened', `Weaken: ${target.name} deals 25% less damage${target.breath?.ignoresWeaken ? ', but his fire burns as before' : ''}`);
    }

    castSlow(hero, target) {
        this.company.slowDown(target);
        return this.describeSpell(hero, target, 'slowed', `Slow: ${target.name} now acts last`);
    }

    castParalyze(hero, target) {
        target.paralyzedTurns = this.paralyzedTurns;
        return this.describeSpell(hero, target, 'paralyzed', `Paralyze: ${target.name} loses ${this.paralyzedTurns} turns`);
    }

    describeSpell(fighter, target, label, text) {
        return { type: 'spell', fighter, target, label, text };
    }

    tossBomb(hero, side) {
        const hits = this.company.bombTargets(hero, side).map(target => {
            const damage = this.company.dice.rollFormula(this.bombDamage);
            this.company.wound(target, damage);
            return { target, damage, hpAfter: target.hp };
        });
        return { type: 'bomb', attacker: hero, hits };
    }

    assassinate(hero, target) {
        hero.isInvisible = false;
        this.company.wound(target, target.hp);
        return { type: 'assassinate', attacker: hero, target, hpAfter: target.hp };
    }

    shootStalactite(hero, target) {
        const check = this.company.dice.check(0, this.stalactiteDifficulty);
        if (check.isSuccess) {
            this.company.chamber.hasStalactite = false;
            this.company.wound(target, target.hp);
        }
        return { type: 'stalactite', attacker: hero, target, check, hpAfter: target.hp };
    }

    lightChamber(hero) {
        return { type: 'light', fighter: hero, check: this.company.chamber.tryToLight(hero, this.company.dice) };
    }

    coatWeapon(hero) {
        hero.hasPoisonedWeapon = true;
        return { type: 'status', fighter: hero, text: 'coats a weapon with rat poison' };
    }

    vanish(hero) {
        hero.isInvisible = true;
        return { type: 'status', fighter: hero, text: 'reads a scroll and vanishes' };
    }
}
