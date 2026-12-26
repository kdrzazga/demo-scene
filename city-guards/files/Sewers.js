class Sewers {
    constructor(guards, dice, fugitive) {
        this.guards = guards;
        this.dice = dice;
        this.fugitive = fugitive;
        this.encounterTable = new EncounterTable(dice);
        this.trapTable = new TrapTable(dice);
        this.finds = new SewerFinds(dice, fugitive);
        this.abilityBook = new AbilityBook(this);
        this.tracesNeeded = 3;
        this.earliestHideout = 5;
        this.latestHideout = 10;
        this.mostCalmChambers = 1;
        this.monsterDie = 3;
        this.trapDie = 10;
        this.highestTrapRoll = 3;
        this.searchDifficulty = 10;
        this.restHealing = '1d10+2';
        this.traces = 0;
        this.silver = 0;
        this.bribesTaken = 0;
        this.calmChambers = 0;
        this.unclaimedAmulets = [];
        this.hasShamanAmulet = false;
        this.chamber = null;
        this.journal = [];
    }

    livingGuards() {
        return this.guards.filter(guard => guard.isAlive());
    }

    isLost() {
        return this.livingGuards().length === 0;
    }

    isHideoutAt(number) {
        return number >= this.latestHideout || (number >= this.earliestHideout && this.traces >= this.tracesNeeded);
    }

    enterNextChamber() {
        const number = (this.chamber?.number ?? 0) + 1;
        this.chamber = {
            number, isHideout: this.isHideoutAt(number), monsterRoll: null, trapRoll: null,
            hasTrap: false, monsters: [], canBeSearched: !this.isHideoutAt(number), hasActed: false
        };
        if (!this.chamber.isHideout) this.fillChamber(this.chamber);
        return this.chamber;
    }

    fillChamber(chamber) {
        const isOverdue = this.calmChambers >= this.mostCalmChambers;
        if (!isOverdue) chamber.monsterRoll = this.dice.roll(this.monsterDie);
        if (isOverdue || chamber.monsterRoll === 1) {
            this.calmChambers = 0;
            chamber.monsters = this.encounterTable.rollMonsters(chamber.number);
            return;
        }
        this.calmChambers++;
        chamber.trapRoll = this.dice.roll(this.trapDie);
        chamber.hasTrap = chamber.trapRoll <= this.highestTrapRoll;
    }

    springTrap() {
        const trap = this.trapTable.spring(this.livingGuards());
        if (trap.preventsSearch) this.chamber.canBeSearched = false;
        this.recoverAmulets();
        return trap;
    }

    search(guard) {
        this.chamber.canBeSearched = false;
        const check = this.dice.check(guard.perception(), this.searchDifficulty);
        const find = check.isSuccess ? this.finds.roll(this.traces) : null;
        if (find?.trace) this.traces++;
        return { check, find };
    }

    loseTrace() {
        this.traces--;
    }

    finishFight(battle) {
        this.silver += battle.bribe;
        if (battle.bribe > 0) this.bribesTaken++;
        if (battle.outcome !== 'victory') {
            this.chamber.canBeSearched = false;
            return;
        }
        this.recoverAmulets();
        const hasKilledShaman = battle.monsters.some(monster => monster.isCaster() && !monster.isAlive());
        if (hasKilledShaman && !this.hasShamanAmulet) {
            this.hasShamanAmulet = true;
            this.unclaimedAmulets.push(new Amulet());
        }
    }

    recoverAmulets() {
        for (const guard of this.guards.filter(candidate => !candidate.isAlive() && candidate.canRepelMagic())) {
            this.unclaimedAmulets.push(guard.amulet);
            guard.amulet = null;
        }
    }

    amuletCandidates() {
        return this.livingGuards().filter(guard => !guard.canRepelMagic());
    }

    amuletWearers() {
        return this.livingGuards().filter(guard => guard.canRepelMagic());
    }

    claimAmulet(guard) {
        guard.amulet = this.unclaimedAmulets.pop();
    }

    swapAmulets(giver, receiver) {
        [giver.amulet, receiver.amulet] = [receiver.amulet, giver.amulet];
    }

    rest() {
        return this.livingGuards().map(guard => {
            if ('secondWind' in guard.supplies) guard.supplies.secondWind = 1;
            return { guard, healed: guard.heal(this.dice.rollFormula(this.restHealing)) };
        });
    }

    healingOptions() {
        return this.livingGuards().flatMap(guard => this.abilityBook.availableFor(guard).map(ability => ({ guard, ability })));
    }
}
