class Battle {
    constructor(guards, monsters, dice) {
        this.guards = guards;
        this.monsters = monsters;
        this.dice = dice;
        this.abilityBook = new AbilityBook(this);
        this.shamanMagic = new ShamanMagic(this);
        this.areaAttacks = new AreaAttacks(this);
        this.sneakAttackDamage = '1d6';
        this.isSneakAttackSpent = false;
        this.damageDealt = new Map();
        this.order = [];
        this.turnIndex = 0;
        this.round = 1;
        this.outcome = null;
        this.allowsRetreat = false;
        this.traitor = null;
        this.playersGuard = null;
        this.surprised = null;
        this.isAmbush = false;
        this.timesHeldBack = 0;
        this.witnesses = [];
        this.bribe = 0;
        this.bribeFormula = '2d6';
        this.weaponInUse = null;
        this.attacksLeft = 0;
        [...guards, ...monsters].forEach(fighter => fighter.clearBattleEffects());
    }

    start() {
        const entries = [...this.livingGuards(), ...this.monsters].map(fighter => {
            const natural = this.dice.roll(20);
            return { fighter, natural, bonus: fighter.initiative, total: natural + fighter.initiative, isSnared: Boolean(fighter.isSnared) };
        });
        entries.sort((first, second) => this.isSurprised(first) - this.isSurprised(second) || first.isSnared - second.isSnared || second.total - first.total || second.bonus - first.bonus);
        this.order = entries.map(entry => entry.fighter);
        this.guards.forEach(guard => {
            guard.isSnared = false;
        });
        return [{ type: 'initiative', entries }, ...this.openTurn()];
    }

    isSurprised({ fighter }) {
        return fighter === this.surprised;
    }

    currentFighter() {
        return this.order[this.turnIndex];
    }

    livingGuards() {
        return this.guards.filter(guard => guard.isAlive());
    }

    livingOpponentsOf(fighter) {
        const living = this.opponentsOf(fighter).filter(opponent => opponent.isAlive());
        const exposed = living.filter(opponent => !opponent.isHoldingBack);
        return exposed.length > 0 ? exposed : living;
    }

    opponentsOf(fighter) {
        return fighter.isGuard ? this.monsters : this.guards;
    }

    alliesOf(fighter) {
        return fighter.isGuard ? this.guards : this.monsters;
    }

    frontRowOf(fighters) {
        const nearestRow = Math.min(...fighters.map(fighter => fighter.row));
        return fighters.filter(fighter => fighter.row === nearestRow);
    }

    isInFrontRow(fighter) {
        return this.frontRowOf(this.alliesOf(fighter).filter(ally => ally.isAlive())).includes(fighter);
    }

    formationOf(fighter) {
        return new Formation(this.alliesOf(fighter).filter(ally => ally.row === fighter.row));
    }

    isBlocked(fighter) {
        return this.formationOf(fighter).isBlocked(fighter);
    }

    targetsFor(attacker, weapon) {
        const opponents = this.livingOpponentsOf(attacker);
        if (opponents.length === 0) return [];
        if (weapon.isRanged) return weapon.isShortRanged ? this.frontRowOf(opponents) : opponents;
        if (!this.isInFrontRow(attacker)) return [];
        const nearest = this.frontRowOf(opponents);
        return this.formationOf(attacker).reachableFor(attacker, nearest, this.formationOf(nearest[0]));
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
        const guard = this.currentFighter();
        const ability = this.availableAbilities().find(option => option.key === key);
        if (!ability || !ability.targets.includes(target)) {
            throw new Error(`${guard.name} cannot use ${key} on ${target.name}`);
        }
        return [this.abilityBook.use(ability, guard, target), ...this.endTurn()];
    }

    defend() {
        const fighter = this.currentFighter();
        if (!this.canDefend()) throw new Error(`${fighter.name} has already attacked`);
        fighter.isDefending = true;
        return [{ type: 'status', fighter, text: 'defends' }, ...this.endTurn()];
    }

    surprise(monster) {
        this.surprised = monster;
        this.isAmbush = true;
    }

    canHoldBack() {
        return this.currentFighter() === this.traitor && !this.weaponInUse && this.livingGuards().length > 1;
    }

    holdBack() {
        const fighter = this.currentFighter();
        if (!this.canHoldBack()) throw new Error(`${fighter.name} cannot hold back`);
        fighter.isHoldingBack = true;
        this.timesHeldBack++;
        return [{ type: 'status', fighter, text: 'holds back' }, ...this.endTurn()];
    }

    noteWitness(guard) {
        if (!this.traitor?.isHoldingBack || guard === this.traitor) return;
        const hasNoticed = this.witnesses.some(witness => witness.guard === guard && witness.time === this.timesHeldBack);
        if (!hasNoticed) this.witnesses.push({ guard, time: this.timesHeldBack });
    }

    canRetreat() {
        return this.allowsRetreat && !this.weaponInUse;
    }

    isLostForPlayer() {
        return this.livingGuards().length === 0 || this.playersGuard?.isAlive() === false;
    }

    retreat() {
        const events = [];
        for (const guard of this.livingGuards()) {
            const pursuer = this.dice.pick(this.monsters.filter(monster => monster.isAlive()));
            events.push(this.strike(pursuer, pursuer.weapons[0], guard));
        }
        this.outcome = this.outcome ?? 'retreat';
        return [...events, { type: 'outcome', outcome: this.outcome }];
    }

    bribingMonster() {
        const living = this.monsters.filter(monster => monster.isAlive());
        const isAlone = living.length === 1 && living[0].offersBribe && this.monsters.length > 1;
        return isAlone && !this.weaponInUse ? living[0] : null;
    }

    takeBribe() {
        const payer = this.bribingMonster();
        this.bribe = this.dice.rollFormula(this.bribeFormula);
        this.outcome = 'victory';
        return [{ type: 'bribe', fighter: payer, silver: this.bribe }, { type: 'outcome', outcome: this.outcome }];
    }

    playMonsterTurn() {
        const monster = this.currentFighter();
        if (monster === this.surprised) return this.loseSurprisedTurn(monster);
        const regrowth = this.regenerate(monster);
        const events = monster.isCaster() ? this.shamanMagic.act(monster) : this.fightWithWeapons(monster);
        if (events.length === 0) events.push({ type: 'status', fighter: monster, text: 'has no room to attack' });
        return [...regrowth, ...events, ...this.endTurn()];
    }

    loseSurprisedTurn(monster) {
        this.surprised = null;
        return [{ type: 'status', fighter: monster, text: 'is caught by surprise' }, ...this.endTurn()];
    }

    regenerate(monster) {
        const wasBurned = monster.isBurned;
        monster.isBurned = false;
        if (monster.regeneration === 0 || !monster.isWounded()) return [];
        if (wasBurned) return [{ type: 'status', fighter: monster, text: 'cannot heal his burns' }];
        const amount = monster.heal(monster.regeneration);
        return [{ type: 'heal', user: monster, target: monster, label: 'Regeneration', amount, hpAfter: monster.hp }];
    }

    fightWithWeapons(monster) {
        const wasHidden = monster.isHidden;
        const events = monster.meleeWeapons().flatMap(weapon => this.strikeWithWeapon(monster, weapon));
        if (events.length === 0 && monster.shotsLeft > 0) {
            monster.shotsLeft--;
            events.push(...this.strikeWithWeapon(monster, monster.rangedWeapon()));
        }
        if (monster.stealth !== null && !wasHidden && events.length > 0 && !this.outcome) events.push(this.tryToHide(monster));
        return events;
    }

    strikeWithWeapon(monster, weapon) {
        const events = [];
        for (let attack = 0; attack < weapon.attacks && !this.outcome; attack++) {
            const targets = this.targetsFor(monster, weapon);
            if (targets.length > 0) events.push(this.strike(monster, weapon, this.dice.pick(targets)));
        }
        return events;
    }

    tryToHide(monster) {
        const watchfulness = Math.max(...this.livingGuards().map(guard => guard.passivePerception));
        const check = this.dice.check(monster.stealth, watchfulness);
        monster.isHidden = check.isSuccess;
        return { type: 'hide', fighter: monster, check };
    }

    endTurn() {
        const fighter = this.currentFighter();
        if (fighter.hexedTurns > 0) fighter.hexedTurns--;
        if (fighter.poisonedTurns > 0) fighter.poisonedTurns--;
        if (fighter.smokedTurns > 0) fighter.smokedTurns--;
        if (fighter.protectedTurns > 0) fighter.protectedTurns--;
        this.weaponInUse = null;
        this.attacksLeft = 0;
        if (!this.outcome) this.advance();
        return this.openTurn();
    }

    openTurn() {
        while (!this.outcome && !this.currentFighter().isAlive()) this.advance();
        if (this.outcome) return [{ type: 'outcome', outcome: this.outcome }];
        const fighter = this.currentFighter();
        fighter.isDefending = false;
        fighter.isHoldingBack = false;
        return [{ type: 'turn', fighter, round: this.round }];
    }

    advance() {
        this.turnIndex++;
        if (this.turnIndex < this.order.length) return;
        this.turnIndex = 0;
        this.round++;
    }

    strike(attacker, weapon, target) {
        const event = weapon.save
            ? this.strikeAgainstSave(attacker, weapon, target)
            : this.strikeAgainstArmor(attacker, weapon, target);
        attacker.isHidden = false;
        if (event.isHit && weapon.isFire) target.isBurned = true;
        if (event.isHit && weapon.isVenomous) this.poison(target, event);
        this.creditDamage(attacker, event.damage);
        return event;
    }

    poison(target, event) {
        target.poisonedTurns = 1;
        event.notes.push('poisoned');
    }

    strikeAgainstArmor(attacker, weapon, target) {
        const hasPack = this.hasPackSupport(attacker);
        const hindrances = this.hindrancesOf(attacker, target);
        const notes = hasPack ? ['in a pack', ...hindrances] : hindrances;
        const { rolls, natural } = this.dice.rollD20(hasPack, hindrances.length > 0);
        const total = natural + weapon.attackBonus;
        const isWarded = target.isInvincible();
        const isCritical = natural === 20 && !isWarded;
        const isHit = !isWarded && (isCritical || (natural !== 1 && total >= target.armorClass));
        const damage = isHit ? this.rollDamage(attacker, weapon, target, isCritical ? 2 : 1, notes) : 0;
        this.wound(target, damage);
        return {
            type: 'attack', attacker, target, weapon, rolls, natural, bonus: weapon.attackBonus, total,
            armorClass: target.armorClass, isHit, isCritical, isWarded, damage, notes, hpAfter: target.hp
        };
    }

    strikeAgainstSave(attacker, weapon, target) {
        const check = this.dice.check(target.saves[weapon.save], weapon.saveDifficulty);
        const isWarded = target.isInvincible();
        const isHit = !check.isSuccess && !isWarded;
        const damage = isHit ? this.dice.rollFormula(weapon.damage) : 0;
        this.wound(target, damage);
        return { type: 'save', attacker, target, weapon, check, isHit, isWarded, damage, notes: [], hpAfter: target.hp };
    }

    hindrancesOf(attacker, target) {
        return [
            attacker.hexedTurns > 0 && 'hexed',
            attacker.poisonedTurns > 0 && 'poisoned',
            attacker.smokedTurns > 0 && 'in smoke',
            target.isDefending && 'the target defends',
            target.isHidden && 'the target hides',
            this.isCovered(target) && 'behind his gang'
        ].filter(Boolean);
    }

    isCovered(target) {
        return Boolean(target.hidesBehindOthers) && this.monsters.some(ally => ally !== target && ally.isAlive());
    }

    rollDamage(attacker, weapon, target, diceMultiplier, notes) {
        const isWeakened = weapon.weakenedDamage && attacker.hp <= attacker.maxHp / 2;
        let damage = this.dice.rollFormula(isWeakened ? weapon.weakenedDamage : weapon.damage, diceMultiplier);
        if (this.canSneakAttack(attacker, target)) {
            damage += this.dice.rollFormula(this.sneakAttackDamage, diceMultiplier);
            this.isSneakAttackSpent = true;
            notes.push('Sneak Attack');
        }
        if (target.isSwarm && !weapon.isMagic) {
            damage = Math.floor(damage / 2);
            notes.push('halved by the swarm');
        }
        return Math.max(1, damage) + this.rollPoison(weapon, target, notes);
    }

    rollPoison(weapon, target, notes) {
        if (!weapon.poison) return 0;
        const check = this.dice.check(target.saves.constitution, weapon.poison.saveDifficulty);
        notes.push(`poison, Constitution ${check.total} vs ${check.difficulty}: ${check.isSuccess ? 'saved' : 'failed'}`);
        return check.isSuccess ? 0 : this.dice.rollFormula(weapon.poison.damage);
    }

    hasPackSupport(attacker) {
        return Boolean(attacker.fightsInPack)
            && this.monsters.some(ally => ally !== attacker && ally.isAlive() && ally.key === attacker.key);
    }

    canSneakAttack(attacker, target) {
        return attacker.isGuard && attacker.hasSneakAttack && !this.isSneakAttackSpent && this.isInFrontRow(target)
            && (this.isAmbush || this.livingGuards().some(guard => guard !== attacker && this.isInFrontRow(guard)));
    }

    creditDamage(attacker, damage) {
        this.damageDealt.set(attacker, this.damageDealtBy(attacker) + damage);
    }

    damageDealtBy(fighter) {
        return this.damageDealt.get(fighter) ?? 0;
    }

    wound(fighter, damage) {
        fighter.takeDamage(damage);
        if (fighter.isGuard && damage > 0) this.noteWitness(fighter);
        if (fighter.surrenderBelow > fighter.hp) this.surrender(fighter);
        else if (!this.monsters.some(monster => monster.isAlive())) this.outcome = 'victory';
        else if (this.isLostForPlayer()) this.outcome = 'defeat';
    }

    surrender(monster) {
        monster.hp = Math.max(1, monster.hp);
        this.outcome = 'accusation';
    }
}
