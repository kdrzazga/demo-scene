class Fight {
    constructor(hunters, vampire, isNight, zombieCount, random, ruleset = new Ruleset('new')) {
        this.ruleset = ruleset;
        this.hunters = hunters;
        this.vampire = vampire;
        this.isNight = isNight;
        this.random = random;
        this.matrix = new FightMatrix(ruleset);
        this.chipCatalog = new ChipCatalog(ruleset);
        this.maxClashes = 2;
        this.actionsPerClash = 3;
        this.zombieMaxHp = 2;
        this.teethHealing = 2;
        this.stakeChance = 0.02;
        this.scareMinHunters = 2;
        this.unstoppableChips = ['sneak-attack'];
        this.scared = [];
        this.clashNumber = 1;
        this.actionNumber = 1;
        this.hunterPlans = null;
        this.vampirePlan = null;
        this.outcome = null;
        this.bites = {};
        this.previousVampireChip = null;
        this.presentKeys = new Set(hunters.map(hunter => hunter.key));
        this.chipsLeft = {};
        for (const hunter of hunters) {
            this.chipsLeft[hunter.key] = this.fullPile(this.chipCatalog.chipsFor(hunter));
        }
        this.chipsLeft[vampire.key] = this.fullPile(this.chipCatalog.vampireChips.filter(chip => isNight || chip.key !== 'fog'));
        this.zombies = Array.from({ length: zombieCount }, () => ({ hp: this.zombieMaxHp, blockedKey: null }));
    }

    activeHunters() {
        return this.hunters.filter(hunter => this.presentKeys.has(hunter.key));
    }

    fullPile(chips) {
        return Object.fromEntries(chips.map(chip => [chip.key, chip.copies]));
    }

    chipKinds(combatant) {
        return Object.keys(this.chipsLeft[combatant.key]);
    }

    copiesLeft(combatant, chip) {
        return this.chipsLeft[combatant.key][chip] || 0;
    }

    availableChips(combatant) {
        return this.chipKinds(combatant).filter(chip => this.playableCopies(combatant, chip) > 0);
    }

    playableCopies(combatant, chip) {
        return chip === 'scare' && !this.scareWorks() ? 0 : this.copiesLeft(combatant, chip);
    }

    scareWorks() {
        return this.activeHunters().length >= this.scareMinHunters;
    }

    limitScares(scareFightsLeft) {
        if (this.vampire.key in this.chipsLeft && 'scare' in this.chipsLeft[this.vampire.key]) {
            this.chipsLeft[this.vampire.key].scare = scareFightsLeft > 0 ? this.copiesLeft(this.vampire, 'scare') : 0;
        }
    }

    targetableHunters(step = this.actionNumber - 1) {
        const isFirstHit = this.clashNumber === 1 && step === 0;
        return this.activeHunters().filter(hunter => !(isFirstHit && hunter.traits.evadesFirstHit));
    }

    targetCount(vampireChip, step = this.actionNumber - 1) {
        const chip = this.chipCatalog.vampireChips.find(candidate => candidate.key === vampireChip);
        return Math.min(chip.targets, this.targetableHunters(step).length);
    }

    placeZombies(hunterKeys) {
        this.zombies.forEach((zombie, index) => {
            zombie.blockedKey = hunterKeys[index] || null;
        });
    }

    zombieBlocking(hunter) {
        return this.zombies.find(zombie => zombie.blockedKey === hunter.key) || null;
    }

    vampireEscapeIsCertain(previousVampireChip) {
        return previousVampireChip === 'fog';
    }

    actionsLeft() {
        return (this.maxClashes - this.clashNumber + 1) * this.actionsPerClash - this.actionNumber + 1;
    }

    clashIsRunning() {
        return this.hunterPlans !== null;
    }

    startClash(hunterPlans, vampirePlan) {
        this.validate(hunterPlans, vampirePlan);
        this.hunterPlans = hunterPlans;
        this.vampirePlan = vampirePlan;
    }

    playAction() {
        if (!this.clashIsRunning()) {
            throw new Error('No clash is running');
        }
        const planned = this.vampirePlan[this.actionNumber - 1];
        const vampireChoice = { chip: planned.chip, targets: this.retarget(planned) };
        const hunterChips = {};
        for (const hunter of this.activeHunters()) {
            hunterChips[hunter.key] = this.hunterPlans[hunter.key][this.actionNumber - 1];
        }
        const report = {
            clashNumber: this.clashNumber,
            actionNumber: this.actionNumber,
            vampireChip: vampireChoice.chip,
            targets: vampireChoice.targets,
            hunterResults: [],
            vampireLoss: 0,
            healing: 0,
            staked: false,
            vampireEscaped: false,
            escapeBlockers: [],
            zombiesKilled: 0,
            scareWorks: vampireChoice.chip === 'scare' && this.scareWorks(),
            outcome: null
        };
        for (const hunter of this.activeHunters()) {
            report.hunterResults.push(this.resolveHunter(hunter, hunterChips[hunter.key], vampireChoice, report));
        }
        this.strikeZombies(report);
        this.applyLosses(report);
        this.applyDepartures(report);
        this.spendChips(hunterChips, vampireChoice);
        this.previousVampireChip = vampireChoice.chip;
        this.outcome = report.outcome = this.findOutcome(report);
        this.advance();
        return report;
    }

    retarget(planned, step = this.actionNumber - 1) {
        const targetable = this.targetableHunters(step).map(hunter => hunter.key);
        const standing = planned.targets.filter(key => targetable.includes(key));
        const others = targetable.filter(key => !standing.includes(key));
        return [...standing, ...others].slice(0, this.targetCount(planned.chip, step));
    }

    advance() {
        this.actionNumber += 1;
        if (this.outcome || this.actionNumber > this.actionsPerClash) {
            this.hunterPlans = null;
            this.vampirePlan = null;
        }
        if (!this.outcome && this.actionNumber > this.actionsPerClash) {
            this.clashNumber += 1;
            this.actionNumber = 1;
        }
    }

    validate(hunterPlans, vampirePlan) {
        if (this.outcome || this.clashIsRunning()) {
            throw new Error('A new clash cannot start now');
        }
        for (const hunter of this.activeHunters()) {
            this.validateChips(hunter, hunterPlans[hunter.key]);
        }
        this.validateChips(this.vampire, vampirePlan.map(choice => choice.chip));
        if (vampirePlan.some(choice => choice.chip === 'scare') && !this.scareWorks()) {
            throw new Error('The vampire can scare only 2 or more hunters');
        }
        vampirePlan.forEach((choice, step) => this.validateTargets(choice, step));
    }

    validateChips(combatant, chips) {
        const enoughCopies = chips.every(chip => chips.filter(other => other === chip).length <= this.copiesLeft(combatant, chip));
        if (chips.length !== this.actionsPerClash || !enoughCopies) {
            throw new Error(`${combatant.name} cannot play ${chips.join(', ')}`);
        }
    }

    validateTargets(vampireChoice, step) {
        const targetable = this.targetableHunters(step).map(hunter => hunter.key);
        const targetsArePresent = vampireChoice.targets.every(key => targetable.includes(key));
        const targetsAreUnique = new Set(vampireChoice.targets).size === vampireChoice.targets.length;
        if (!targetsArePresent || !targetsAreUnique || vampireChoice.targets.length !== this.targetCount(vampireChoice.chip, step)) {
            throw new Error('The vampire chose wrong targets');
        }
    }

    resolveHunter(hunter, chip, vampireChoice, report) {
        const cell = this.matrix.lookup(this.isNight, chip, vampireChoice.chip);
        const targeted = vampireChoice.targets.includes(hunter.key);
        const zombie = this.chipCanBeIntercepted(chip) ? this.zombieBlocking(hunter) : null;
        const scared = report.scareWorks && targeted;
        const result = {
            hunter: hunter,
            chip: chip,
            targeted: targeted,
            vampireLoss: scared && !this.unstoppableChips.includes(chip) ? 0 : this.vampireLossFrom(chip, cell, zombie),
            hunterLoss: targeted ? cell.hunterLoss : 0,
            zombie: scared ? null : zombie,
            fled: scared,
            scared: scared,
            fleeBlocked: false,
            knockedOut: false,
            infected: false,
            bitten: false
        };
        if (scared) {
            this.scared.push(hunter.key);
        } else if (chip === 'hunter-escape') {
            result.fleeBlocked = targeted && cell.escapeBlocked;
            result.fled = !result.fleeBlocked;
        }
        if (vampireChoice.chip === 'vampire-escape' && !zombie && cell.escapeBlocked && !this.vampireEscapeIsCertain(this.previousVampireChip)) {
            report.escapeBlockers.push(hunter);
        }
        if (this.canStake(chip, vampireChoice.chip, zombie) && this.random() < this.stakeChance) {
            report.staked = true;
            result.staked = true;
        }
        report.vampireLoss += result.vampireLoss;
        return result;
    }

    chipCanBeIntercepted(chip) {
        return !['hunter-dodge', 'hunter-escape', 'pike', ...this.unstoppableChips].includes(chip);
    }

    vampireLossFrom(chip, cell, zombie) {
        if (!zombie) {
            return cell.vampireLoss;
        }
        return chip === 'axe' ? 1 : 0;
    }

    canStake(chip, vampireChip, zombie) {
        return !this.isNight && !zombie && chip === 'peg' && vampireChip === 'strength';
    }

    strikeZombies(report) {
        const strikes = report.hunterResults.filter(result => result.zombie);
        for (const strike of strikes) {
            strike.zombie.hp -= this.zombieDamage(strike.chip);
        }
        for (const strike of strikes.filter(result => result.chip === 'sword')) {
            const another = this.zombies.find(zombie => zombie.hp > 0);
            if (another) {
                another.hp = 0;
            }
        }
        const survivors = this.zombies.filter(zombie => zombie.hp > 0);
        report.zombiesKilled = this.zombies.length - survivors.length;
        this.zombies = survivors;
    }

    zombieDamage(chip) {
        if (chip === 'crucifix') {
            return 0;
        }
        return chip === 'knife' ? 1 : this.zombieMaxHp;
    }

    applyLosses(report) {
        for (const result of report.hunterResults) {
            result.hunter.changeHp(-result.hunterLoss);
            result.knockedOut = !result.hunter.isAlive();
            if (result.hunterLoss > 0 && report.vampireChip === 'rats') {
                result.infected = true;
                result.hunter.infected = true;
            }
            if (result.hunterLoss > 0 && report.vampireChip === 'teeth') {
                report.healing = this.teethHealing;
                result.bitten = this.ruleset.bitesBleed;
                this.bites[result.hunter.key] = (this.bites[result.hunter.key] || 0) + 1;
            }
        }
        this.vampire.changeHp(report.staked ? -this.vampire.hp : report.healing - report.vampireLoss);
    }

    applyDepartures(report) {
        for (const result of report.hunterResults) {
            if (result.fled || result.knockedOut) {
                this.presentKeys.delete(result.hunter.key);
            }
        }
        report.vampireEscaped = report.vampireChip === 'vampire-escape' && this.vampire.isAlive() && report.escapeBlockers.length === 0;
    }

    spendChips(hunterChips, vampireChoice) {
        for (const [key, chip] of Object.entries(hunterChips)) {
            this.chipsLeft[key][chip] -= 1;
        }
        this.chipsLeft[this.vampire.key][vampireChoice.chip] -= 1;
    }

    findOutcome(report) {
        if (!this.vampire.isAlive()) {
            return 'vampire-killed';
        }
        if (report.vampireEscaped) {
            return 'vampire-escaped';
        }
        if (this.presentKeys.size === 0) {
            return 'hunters-gone';
        }
        return this.actionsLeft() === 1 ? 'time-up' : null;
    }
}
