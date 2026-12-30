class DragonBattle extends Battle {
    constructor(heroes, dragon, traitors, dice, hasSpottedRings) {
        super(heroes, [dragon, ...traitors], dice);
        this.dragon = dragon;
        this.traitors = traitors;
        this.crossfireSavePenalty = 2;
        this.suddenFireDamage = '3d6';
        this.hasSpottedRings = hasSpottedRings;
        this.isBaronCalled = false;
        this.chamber.isLightTried = true;
    }

    start() {
        if (this.hasSpottedRings) return super.start();
        const entries = this.heroes
            .filter(hero => hero.isMercenary && hero.isAlive())
            .map(hero => ({ hero, check: hero.lookForRings(this.dice) }));
        this.hasSpottedRings = entries.some(entry => entry.check.isSuccess);
        return [{ type: 'rings', entries, hasSpottedRings: this.hasSpottedRings }, ...super.start()];
    }

    breatheSuddenly() {
        const hits = this.heroes.map(target => {
            const damage = this.dice.rollFormula(this.suddenFireDamage);
            const isAbsorbed = this.wound(target, damage) === 0;
            return { target, check: null, damage, isAbsorbed, hpAfter: target.hp };
        });
        const readers = this.heroes.filter(hero => this.abilityBook.burnScrollsOf(hero));
        return [
            { type: 'breath', attacker: this.dragon, hits },
            ...readers.map(fighter => ({ type: 'status', fighter, text: 'loses all scrolls in the fire' })),
            ...this.collapseServants()
        ];
    }

    isCrossfire() {
        return this.dragon.isAlive() && this.traitors.some(traitor => traitor.isAlive());
    }

    hasAdvantage(attacker) {
        return super.hasAdvantage(attacker) || this.isShotInTheBack(attacker);
    }

    isShotInTheBack(attacker) {
        return this.traitors.includes(attacker) && this.isCrossfire();
    }

    breathSaveBonus(target) {
        return super.breathSaveBonus(target) - (this.isCrossfire() ? this.crossfireSavePenalty : 0);
    }

    strikeAgainstArmor(attacker, weapon, target) {
        const isShotInTheBack = this.isShotInTheBack(attacker);
        const event = super.strikeAgainstArmor(attacker, weapon, target);
        if (isShotInTheBack) event.notes.push('in the back');
        return event;
    }

    targetsFor(attacker, weapon) {
        if (weapon.isRanged || attacker === this.dragon) return super.targetsFor(attacker, weapon);
        const visible = this.visibleOpponentsOf(attacker);
        if (this.traitors.includes(attacker)) {
            const nearestRow = this.backRowOf(visible);
            return visible.filter(opponent => opponent.row === nearestRow);
        }
        return visible.filter(opponent => opponent === this.dragon
            ? this.isInFrontRow(attacker) && !this.isBlocked(attacker)
            : this.canReachTraitors(attacker));
    }

    canReachTraitors(hero) {
        const standing = this.heroes.filter(ally => ally.isStanding());
        return !this.dragon.isAlive() || hero.row === this.backRowOf(standing);
    }

    backRowOf(fighters) {
        return Math.max(...fighters.map(fighter => fighter.row));
    }

    canCallBaron() {
        return this.hasSpottedRings && !this.isBaronCalled && !this.weaponInUse
            && this.dragon.isAlive() && this.currentFighter().isMercenary;
    }

    availableAbilities() {
        const abilities = super.availableAbilities();
        if (!this.canCallBaron()) return abilities;
        return [...abilities, { key: 'callBaron', label: 'Call him Baron', uses: 1, targets: [this.currentFighter()] }];
    }

    useAbility(key, target) {
        return key === 'callBaron' ? this.callBaron() : super.useAbility(key, target);
    }

    callBaron() {
        const caller = this.currentFighter();
        if (!this.canCallBaron()) throw new Error(`${caller.name} cannot call the Baron`);
        this.isBaronCalled = true;
        this.dragon.losesTurn = true;
        return [{ type: 'status', fighter: caller, text: 'shouts: "Baron!"' }, ...this.endTurn()];
    }

    loseTurn(fighter) {
        const event = super.loseTurn(fighter);
        return fighter === this.dragon ? { ...event, text: 'stares at his rings and hesitates' } : event;
    }

    playMonsterTurn() {
        const fighter = this.currentFighter();
        if (fighter === this.dragon) return super.playMonsterTurn();
        const events = this.needsPotion(fighter) ? [this.drinkPotion(fighter)] : this.strikeWeakest(fighter);
        if (events.length === 0) events.push({ type: 'status', fighter, text: 'sees no one to attack' });
        return [...events, ...this.endTurn()];
    }

    needsPotion(traitor) {
        return traitor.supplyOf('healingPotion') > 0 && traitor.hp < traitor.maxHp / 2;
    }

    drinkPotion(traitor) {
        traitor.spend('healingPotion');
        return this.abilityBook.heal('healingPotion', 'Healing potion', traitor, traitor);
    }

    strikeWeakest(traitor) {
        const weapon = traitor.weapons.find(candidate => candidate.isRanged === this.dragon.isAlive());
        const events = [];
        for (let attack = 0; attack < weapon.attacks && !this.outcome; attack++) {
            const target = this.weakestOf(this.targetsFor(traitor, weapon));
            if (!target) break;
            events.push(this.strike(traitor, weapon, target), ...this.collapseServants());
        }
        return events;
    }

    weakestOf(targets) {
        const mercenaries = targets.filter(target => target.isMercenary);
        const candidates = mercenaries.length > 0 ? mercenaries : targets;
        return [...candidates].sort((first, second) => first.hp - second.hp)[0];
    }
}
