class AbilityBook {
    constructor(company) {
        this.company = company;
        this.poisonTurns = 3;
        this.bombDamage = '2d6-2';
        this.stalactiteDifficulty = 2;
        this.shieldBonus = 2;
        this.weakenedShare = 0.75;
        this.paralyzedTurns = 2;
        this.shieldRounds = 2;
        this.weakenRounds = 3;
        this.averageIntelligence = 10;
        this.brightIntelligence = 14;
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
                isMagic: true,
                findOwner: hero => hero,
                findTargets: hero => hero.isInvisible ? [] : [hero],
                apply: hero => this.vanish(hero)
            },
            {
                key: 'produceFlame',
                label: 'Produce Flame',
                isMagic: true,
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

    burnScrollsOf(hero) {
        const scrollKeys = this.abilities
            .filter(ability => ability.group === 'scroll' && hero.supplyOf(ability.key) > 0)
            .map(ability => ability.key);
        scrollKeys.forEach(key => {
            hero.supplies[key] = 0;
        });
        return scrollKeys.length > 0;
    }

    describeMagicOf(hero) {
        return this.abilities
            .filter(ability => ability.isMagic || ability.group === 'scroll')
            .map(ability => ({ ability, uses: this.countUses(ability, hero) }))
            .filter(({ uses }) => uses > 0)
            .map(({ ability, uses }) => ability.countUses ? ability.label : `${ability.label} ${uses}`)
            .join(', ');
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

    rollDuration(baseRounds, caster) {
        return baseRounds + this.intelligenceRounds(caster) + this.company.dice.roll(2) - 1;
    }

    intelligenceRounds(caster) {
        if (caster.intelligence >= this.brightIntelligence) return 2;
        return caster.intelligence >= this.averageIntelligence ? 1 : 0;
    }

    castShield(hero, target) {
        const rounds = this.rollDuration(this.shieldRounds, hero);
        target.shieldBonus = this.shieldBonus;
        target.receiveSpell('magicShield', hero, rounds);
        return this.describeSpell(hero, target, `+${this.shieldBonus} AC`, `Magic shield: ${target.name} has +${this.shieldBonus} AC for ${rounds} rounds`);
    }

    castWeaken(hero, target) {
        const rounds = this.rollDuration(this.weakenRounds, hero);
        target.damageShare = this.weakenedShare;
        target.receiveSpell('weaken', hero, rounds);
        const fireNote = target.breath?.ignoresWeaken ? ', but his fire burns as before' : '';
        const regenerationNote = target.regeneration > 0 ? ' and does not regenerate' : '';
        return this.describeSpell(hero, target, 'weakened',
            `Weaken: for ${rounds} rounds ${target.name} deals 25% less damage${regenerationNote}${fireNote}`);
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
