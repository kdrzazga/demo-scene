class Battle {
    constructor(heroes, monsters, dice, chamber = new Chamber(1, false)) {
        this.heroes = heroes;
        this.monsters = monsters;
        this.dice = dice;
        this.chamber = chamber;
        this.abilityBook = new AbilityBook(this);
        this.ambushDamage = 5;
        this.enemiesPerRow = 2;
        this.bombRowCount = 2;
        this.sneakAttackFormula = '1d6';
        this.poisonFormula = '1d4';
        this.order = [];
        this.slowedForNextRound = [];
        this.monsters.forEach(monster => monster.clearSpells());
        this.turnIndex = 0;
        this.round = 1;
        this.fightersWhoActed = new Set();
        this.outcome = null;
        this.weaponInUse = null;
        this.attacksLeft = 0;
        this.isSneakAttackSpent = false;
    }

    start() {
        const entries = [...this.heroes, ...this.monsters].filter(fighter => fighter.isAlive()).map(fighter => {
            const natural = this.dice.roll(20);
            return { fighter, natural, bonus: fighter.initiative, total: natural + fighter.initiative };
        });
        entries.sort((first, second) => second.total - first.total || second.bonus - first.bonus);
        this.order = entries.map(entry => entry.fighter);
        return [{ type: 'initiative', entries }, ...this.openTurn()];
    }

    currentFighter() {
        return this.order[this.turnIndex];
    }

    fallen() {
        return [...this.heroes, ...this.monsters].filter(fighter => !fighter.isAlive());
    }

    opponentsOf(fighter) {
        return fighter.isHero ? this.monsters : this.heroes;
    }

    alliesOf(fighter) {
        return fighter.isHero ? this.heroes : this.monsters;
    }

    frontRowOf(fighters) {
        return Math.min(...fighters.map(fighter => fighter.row));
    }

    isInFrontRow(fighter) {
        return fighter.row === this.frontRowOf(this.alliesOf(fighter).filter(ally => ally.isStanding()));
    }

    visibleOpponentsOf(fighter) {
        return this.opponentsOf(fighter).filter(opponent => opponent.isStanding() && !opponent.isInvisible);
    }

    targetsFor(attacker, weapon) {
        const visible = this.visibleOpponentsOf(attacker);
        if (weapon.isRanged) return visible;
        if (!this.isInFrontRow(attacker)) return [];
        const frontRow = this.frontRowOf(visible);
        return this.reachableFor(attacker, visible.filter(opponent => opponent.row === frontRow));
    }

    bombableRowsFor(attacker) {
        const visible = this.visibleOpponentsOf(attacker);
        if (visible.length === 0) return [];
        const frontRow = this.frontRowOf(visible);
        const formation = this.opponentsOf(attacker).filter(opponent => opponent.row === frontRow);
        const rows = [];
        for (let start = 0; start < formation.length; start += this.enemiesPerRow) {
            rows.push(formation.slice(start, start + this.enemiesPerRow).filter(opponent => visible.includes(opponent)));
        }
        return rows.filter(row => row.length > 0);
    }

    bombTargets(attacker, side) {
        const rows = this.bombableRowsFor(attacker);
        return (side === 'top' ? rows.slice(0, this.bombRowCount) : rows.slice(-this.bombRowCount)).flat();
    }

    hasTwoBombSides(attacker) {
        return this.bombableRowsFor(attacker).length > this.bombRowCount;
    }

    formationOf(fighter) {
        return new Formation(this.alliesOf(fighter).filter(ally => ally.row === fighter.row));
    }

    isBlocked(fighter) {
        return this.formationOf(fighter).isBlocked(fighter);
    }

    reachableFor(attacker, targets) {
        if (targets.length === 0) return [];
        return this.formationOf(attacker).reachableFor(attacker, targets, this.formationOf(targets[0]));
    }

    availableWeapons() {
        const fighter = this.currentFighter();
        const weapons = this.weaponInUse ? [this.weaponInUse] : fighter.weapons;
        return weapons.filter(weapon => this.targetsFor(fighter, weapon).length > 0);
    }

    availableAbilities() {
        return this.weaponInUse ? [] : this.abilityBook.availableFor(this.currentFighter());
    }

    canDefend() {
        return !this.weaponInUse;
    }

    attack(weapon, target) {
        const attacker = this.currentFighter();
        if (!this.availableWeapons().includes(weapon) || !this.targetsFor(attacker, weapon).includes(target)) {
            throw new Error(`${attacker.name} cannot attack ${target.name} with ${weapon.name}`);
        }
        if (!this.weaponInUse) {
            this.weaponInUse = weapon;
            this.attacksLeft = weapon.attacks;
        }
        const events = [this.strike(attacker, weapon, target)];
        this.attacksLeft--;
        const canContinue = !this.outcome && this.attacksLeft > 0 && this.availableWeapons().length > 0;
        return canContinue ? events : [...events, ...this.endTurn()];
    }

    useAbility(key, target) {
        const hero = this.currentFighter();
        const ability = this.availableAbilities().find(option => option.key === key);
        if (!ability || !ability.targets.includes(target)) {
            throw new Error(`${hero.name} cannot use ${key} on ${target.name}`);
        }
        return [this.abilityBook.use(key, hero, target), this.endTurn()].flat();
    }

    defend() {
        const fighter = this.currentFighter();
        if (!this.canDefend()) throw new Error(`${fighter.name} has already attacked`);
        fighter.isDefending = true;
        return [{ type: 'status', fighter, text: 'defends' }, ...this.endTurn()];
    }

    playMonsterTurn() {
        const monster = this.currentFighter();
        monster.turnsTaken++;
        const events = this.takeMonsterAction(monster);
        if (events.length === 0) events.push({ type: 'status', fighter: monster, text: this.idleReasonOf(monster) });
        return [...events, ...this.endTurn()];
    }

    idleReasonOf(monster) {
        return this.isBlocked(monster) ? 'is stuck behind the others and waits' : 'sees no one to attack';
    }

    takeMonsterAction(monster) {
        if (monster.isBreathDue()) return this.breathe(monster);
        if (monster.isWhirlwindDue()) return this.whirl(monster);
        return this.gazeAndStrike(monster);
    }

    whirlwindLinesFor(attacker) {
        const visible = this.visibleOpponentsOf(attacker);
        if (visible.length === 0 || !this.isInFrontRow(attacker)) return [];
        const nearest = visible.filter(opponent => opponent.row === this.frontRowOf(visible));
        const lines = attacker.isHero
            ? this.formationOf(nearest[0]).columns().map(column => column.filter(opponent => nearest.includes(opponent)))
            : [nearest, visible.filter(opponent => opponent.row === 2 && !nearest.includes(opponent))];
        return lines.filter(line => line.length > 0);
    }

    whirl(attacker) {
        const { weapon, frontTargets, secondRowTargets } = attacker.whirlwind;
        const [front, second = []] = this.whirlwindLinesFor(attacker);
        if (!front) return [];
        const targets = [...this.dice.pickSeveral(front, frontTargets), ...this.dice.pickSeveral(second, secondRowTargets)];
        const strikes = [];
        const collapses = [];
        for (const target of targets) {
            if (this.outcome || !target.isStanding()) continue;
            strikes.push(this.strike(attacker, weapon, target));
            collapses.push(...this.collapseServants());
        }
        return [{ type: 'whirlwind', attacker, weapon, strikes }, ...collapses];
    }

    gazeAndStrike(monster) {
        const events = monster.gaze ? this.gazeAtSomeone(monster) : [];
        for (const weapon of monster.weapons) {
            for (let attack = 0; attack < weapon.attacks && !this.outcome; attack++) {
                const targets = this.targetsFor(monster, weapon);
                if (targets.length === 0) break;
                events.push(this.strike(monster, weapon, this.dice.pick(targets)), ...this.collapseServants());
            }
        }
        return events;
    }

    gazeAtSomeone(monster) {
        const targets = this.visibleOpponentsOf(monster);
        if (targets.length === 0) return [];
        const target = this.dice.pick(targets);
        const check = this.dice.check(target.constitution, monster.gaze.saveDifficulty);
        if (!check.isSuccess) this.freeze(target);
        return [{ type: 'gaze', attacker: monster, target, check }];
    }

    freeze(target) {
        target.gazeFailures++;
        target.isPetrified = target.gazeFailures > 1;
        target.losesTurn = !target.isPetrified;
        this.updateOutcome();
    }

    breathe(monster) {
        const breath = monster.breath;
        const targets = this.visibleOpponentsOf(monster).filter(opponent => opponent.row <= breath.lastRowReached);
        if (targets.length === 0) return [];
        const rolledDamage = this.dice.rollFormula(breath.damage);
        const fullDamage = breath.ignoresWeaken ? rolledDamage : this.weakenedDamage(monster, rolledDamage);
        const hits = targets.map(target => {
            const check = this.dice.check(this.breathSaveBonus(target), breath.saveDifficulty);
            const damage = check.isSuccess ? Math.floor(fullDamage / 2) : fullDamage;
            const isAbsorbed = this.wound(target, damage) === 0;
            return { target, check, damage, isAbsorbed, hpAfter: target.hp };
        });
        return [{ type: 'breath', attacker: monster, hits }, ...this.collapseServants()];
    }

    collapseServants() {
        return this.heroes.filter(hero => hero.hasLostMaster()).map(servant => {
            this.wound(servant, servant.hp);
            return { type: 'collapse', target: servant, hpAfter: servant.hp };
        });
    }

    endTurn() {
        this.fightersWhoActed.add(this.currentFighter());
        this.weaponInUse = null;
        this.attacksLeft = 0;
        if (!this.outcome) this.advance();
        return this.openTurn();
    }

    openTurn() {
        const events = [];
        this.isSneakAttackSpent = false;
        while (!this.outcome) {
            const fighter = this.currentFighter();
            events.push(...this.fadeSpellsOf(fighter));
            if (fighter.isStanding()) {
                events.push(...this.prepareTurn(fighter));
                if (fighter.losesTurn || fighter.paralyzedTurns > 0) {
                    events.push(this.loseTurn(fighter));
                } else if (fighter.isAlive()) {
                    events.push({ type: 'turn', fighter, round: this.round, order: [...this.order] });
                    return events;
                }
            }
            if (!this.outcome) this.advance();
        }
        events.push({ type: 'outcome', outcome: this.outcome });
        return events;
    }

    fadeSpellsOf(caster) {
        return this.order.flatMap(target => target.fadeSpellsOf(caster)
            .filter(() => target.isAlive())
            .map(key => ({ type: 'fade', target, key })));
    }

    canRegenerate(fighter) {
        return fighter.regeneration > 0 && fighter.isWounded() && !this.chamber.isLit && !fighter.isWeakened();
    }

    prepareTurn(fighter) {
        const events = [];
        fighter.isDefending = false;
        if (fighter.isHero) fighter.turnsTaken++;
        if (fighter.poisonTurnsLeft > 0) events.push(this.sufferPoison(fighter));
        if (this.canRegenerate(fighter)) events.push(this.regenerate(fighter));
        return events;
    }

    regenerate(fighter) {
        const amount = fighter.heal(fighter.regeneration);
        return { type: 'heal', user: fighter, target: fighter, label: 'Regeneration', amount, hpAfter: fighter.hp };
    }

    loseTurn(fighter) {
        const isParalyzed = fighter.paralyzedTurns > 0;
        if (isParalyzed) fighter.paralyzedTurns--;
        fighter.losesTurn = false;
        this.fightersWhoActed.add(fighter);
        return { type: 'status', fighter, text: isParalyzed ? 'is paralyzed' : 'cannot move this turn' };
    }

    slowDown(target) {
        target.isSlowed = true;
        const hasYetToAct = this.order.indexOf(target) > this.turnIndex;
        if (hasYetToAct) this.moveToEnd(target);
        else this.slowedForNextRound.push(target);
    }

    moveToEnd(fighter) {
        this.order = [...this.order.filter(other => other !== fighter), fighter];
    }

    advance() {
        this.turnIndex++;
        if (this.turnIndex === this.order.length) {
            this.turnIndex = 0;
            this.round++;
            this.slowedForNextRound.forEach(fighter => this.moveToEnd(fighter));
            this.slowedForNextRound = [];
        }
    }

    strike(attacker, weapon, target) {
        const event = weapon.saveDifficulty
            ? this.strikeAgainstSave(attacker, weapon, target)
            : this.strikeAgainstArmor(attacker, weapon, target);
        attacker.isInvisible = false;
        attacker.wieldedWeapon = weapon;
        return event;
    }

    strikeAgainstArmor(attacker, weapon, target) {
        const isAmbush = this.isAmbush(attacker, target);
        const { rolls, natural } = this.dice.rollD20(
            isAmbush || this.hasAdvantage(attacker), target.isDefending);
        const total = natural + weapon.attackBonus;
        const armorClass = target.armorClass();
        const isCritical = natural === 20;
        const isHit = isCritical || (natural !== 1 && total >= armorClass);
        const notes = [];
        let damage = 0;
        let isAbsorbed = false;
        if (isHit) {
            damage = this.weakenedDamage(attacker,
                this.softenBySwarm(target, this.rollDamage(attacker, weapon, isAmbush, isCritical ? 2 : 1, notes), notes)
                + this.rollVenom(weapon, target, notes));
            isAbsorbed = this.wound(target, damage) === 0;
            this.applyWeaponPoison(attacker, target, notes);
        }
        return {
            type: 'attack', attacker, target, weapon, rolls, natural, bonus: weapon.attackBonus, total, armorClass,
            isHit, isCritical, damage, isAbsorbed, notes, hpAfter: target.hp
        };
    }

    strikeAgainstSave(attacker, weapon, target) {
        const { rolls, natural } = this.dice.rollD20();
        const total = natural + target.dexterity;
        const isHit = total < weapon.saveDifficulty;
        const damage = isHit ? this.weakenedDamage(attacker, this.dice.rollFormula(weapon.damage)) : 0;
        const isAbsorbed = isHit && this.wound(target, damage) === 0;
        return {
            type: 'save', attacker, target, weapon, rolls, natural, bonus: target.dexterity, total,
            difficulty: weapon.saveDifficulty, isHit, damage, isAbsorbed, hpAfter: target.hp
        };
    }

    rollDamage(attacker, weapon, isAmbush, diceMultiplier, notes) {
        const isWeakened = weapon.weakenedDamage && attacker.hp <= attacker.maxHp / 2;
        let damage = this.dice.rollFormula(isWeakened ? weapon.weakenedDamage : weapon.damage, diceMultiplier);
        if (weapon.extraDamage) {
            damage += this.dice.rollFormula(weapon.extraDamage.formula, diceMultiplier);
            notes.push(`with ${weapon.extraDamage.kind}`);
        }
        if (isAmbush) {
            damage += this.ambushDamage;
            notes.push('Ambush');
        }
        if (this.canSneakAttack(attacker)) {
            damage += this.dice.rollFormula(this.sneakAttackFormula, diceMultiplier);
            this.isSneakAttackSpent = true;
            notes.push('Sneak Attack');
        }
        return Math.max(1, damage);
    }

    weakenedDamage(attacker, damage) {
        return attacker.damageShare === 1 ? damage : Math.max(1, Math.floor(damage * attacker.damageShare));
    }

    rollVenom(weapon, target, notes) {
        if (!weapon.venom) return 0;
        const check = this.dice.check(target.constitution, weapon.venom.saveDifficulty);
        notes.push(`venom, CON ${check.total} vs ${check.difficulty}: ${check.isSuccess ? 'saved' : 'failed'}`);
        return check.isSuccess ? 0 : this.dice.rollFormula(weapon.venom.damage);
    }

    softenBySwarm(target, damage, notes) {
        if (!target.hasPassive('swarm')) return damage;
        notes.push('halved by the swarm');
        return Math.max(1, Math.floor(damage / 2));
    }

    hasAdvantage(attacker) {
        return attacker.isInvisible || this.hasPackSupport(attacker);
    }

    breathSaveBonus(target) {
        return target.dexterity;
    }

    hasPackSupport(attacker) {
        return attacker.hasPassive('packTactics')
            && this.alliesOf(attacker).some(ally => ally !== attacker && ally.isAlive() && ally.hasPassive('packTactics'));
    }

    isAmbush(attacker, target) {
        return attacker.hasPassive('ambush') && this.round === 1 && !this.fightersWhoActed.has(target);
    }

    canSneakAttack(attacker) {
        return attacker.hasPassive('sneakAttack') && !this.isSneakAttackSpent
            && this.alliesOf(attacker).some(ally => ally !== attacker && ally.isAlive() && ally.row === 1);
    }

    applyWeaponPoison(attacker, target, notes) {
        if (!attacker.hasPoisonedWeapon) return;
        attacker.hasPoisonedWeapon = false;
        target.poisonTurnsLeft = this.abilityBook.poisonTurns;
        notes.push('Poisoned');
    }

    sufferPoison(fighter) {
        const damage = this.dice.rollFormula(this.poisonFormula);
        fighter.poisonTurnsLeft--;
        const isAbsorbed = this.wound(fighter, damage) === 0;
        return { type: 'poison', target: fighter, damage, isAbsorbed, hpAfter: fighter.hp };
    }

    wound(fighter, damage) {
        const dealt = fighter.takeDamage(damage);
        this.updateOutcome();
        return dealt;
    }

    updateOutcome() {
        const isAnyHeroStanding = this.heroes.some(hero => hero.isStanding());
        const isAnyMercenaryAlive = this.heroes.some(hero => hero.isMercenary && hero.isAlive());
        if (!this.monsters.some(monster => monster.isAlive())) this.outcome = 'victory';
        else if (!isAnyMercenaryAlive || !isAnyHeroStanding) this.outcome = 'defeat';
    }
}
