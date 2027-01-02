class GuardFight extends Fight {
    constructor(hunters, guard, isNight, random) {
        super(hunters, guard, isNight, 0, random);
        this.maxClashes = 1;
        this.guardDamage = 1;
        this.harmlessChips = ['crucifix', 'hunter-dodge', 'hunter-escape'];
        this.lightChips = ['knife', 'pike'];
        this.chipsLeft[guard.key] = { zombie: this.actionsPerClash };
    }

    targetableHunters() {
        return this.activeHunters();
    }

    targetCount() {
        return Math.min(1, this.activeHunters().length);
    }

    damageToGuard(chip) {
        if (this.harmlessChips.includes(chip)) {
            return 0;
        }
        return this.lightChips.includes(chip) ? 1 : this.zombieMaxHp;
    }

    resolveHunter(hunter, chip, guardChoice, report) {
        const targeted = guardChoice.targets.includes(hunter.key);
        const guardLoss = this.damageToGuard(chip);
        report.vampireLoss += guardLoss;
        return {
            hunter: hunter,
            chip: chip,
            targeted: targeted,
            vampireLoss: guardLoss,
            hunterLoss: targeted && !this.harmlessChips.includes(chip) ? this.guardDamage : 0,
            zombie: null,
            fled: chip === 'hunter-escape',
            fleeBlocked: false,
            knockedOut: false,
            infected: false
        };
    }

    applyLosses(report) {
        report.vampireLoss = Math.min(report.vampireLoss, this.vampire.hp);
        super.applyLosses(report);
    }

    findOutcome() {
        if (!this.vampire.isAlive()) {
            return 'guard-destroyed';
        }
        if (this.presentKeys.size === 0) {
            return 'hunters-gone';
        }
        return this.actionsLeft() === 1 ? 'guard-stands' : null;
    }
}
